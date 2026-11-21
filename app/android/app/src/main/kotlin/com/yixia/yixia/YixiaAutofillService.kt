package com.yixia.yixia

import android.app.PendingIntent
import android.app.assist.AssistStructure
import android.content.Intent
import android.os.CancellationSignal
import android.service.autofill.AutofillService
import android.service.autofill.FillCallback
import android.service.autofill.FillRequest
import android.service.autofill.FillResponse
import android.service.autofill.SaveCallback
import android.service.autofill.SaveInfo
import android.service.autofill.SaveRequest
import android.text.InputType
import android.view.autofill.AutofillId
import android.widget.RemoteViews
import java.util.UUID

internal data class FillSession(val fields: Map<String, AutofillId>,
    val packageName: String, val domain: String, val created: Long = System.currentTimeMillis())

/** Save only real login nodes, never call a card/OTP or username-only form PASSWORD. */
internal fun loginSaveInfo(fields: Map<String, AutofillId>): SaveInfo? {
    val user = fields["username"] ?: return null
    val password = fields["password"] ?: return null
    // Default lifecycle: don't force SAVE_ON_ALL_VIEWS_INVISIBLE on transient views.
    return SaveInfo.Builder(SaveInfo.SAVE_DATA_TYPE_USERNAME or SaveInfo.SAVE_DATA_TYPE_PASSWORD,
        arrayOf(user, password)).build()
}
internal object AutofillSessions {
    private val sessions = mutableMapOf<String, FillSession>()
    private val captures = mutableMapOf<String, Pair<Long, Map<String, Any?>>>()
    @Synchronized fun put(value: FillSession): String {
        sessions.entries.removeAll { System.currentTimeMillis() - it.value.created > 300_000 }
        if (sessions.size > 20) sessions.clear()
        return UUID.randomUUID().toString().also { sessions[it] = value }
    }
    @Synchronized fun peek(id: String): FillSession? = sessions[id]?.takeIf { System.currentTimeMillis() - it.created <= 300_000 }
    @Synchronized fun take(id: String): FillSession? = peek(id).also { sessions.remove(id) }
    @Synchronized fun cancel(id: String) { sessions.remove(id) }
    @Synchronized fun putCapture(value: Map<String, Any?>): String {
        captures.clear()
        return UUID.randomUUID().toString().also { captures[it] = System.currentTimeMillis() to value }
    }
    @Synchronized fun capture(id: String): Map<String, Any?>? = captures.remove(id)?.takeIf { System.currentTimeMillis() - it.first <= 300_000 }?.second
}

/** Authenticated picker: no vault data is ever cached by this service. */
class YixiaAutofillService : AutofillService() {
    private data class Form(val fields: MutableMap<String, AssistStructure.ViewNode> = linkedMapOf(),
        val domains: MutableSet<String> = mutableSetOf(), var count: Int = 0, var focusedRole: String? = null)
    private fun inspect(structure: AssistStructure): Form {
        val form = Form()
        var fallbackUser: AssistStructure.ViewNode? = null
        fun visit(node: AssistStructure.ViewNode, depth: Int) {
            if (depth > 40 || ++form.count > 2000) return
            node.webDomain?.takeIf { it.length <= 255 }?.let { form.domains.add(it.lowercase()) }
            val hints = node.autofillHints?.map { it.lowercase() } ?: emptyList()
            val html = node.htmlInfo?.attributes?.associate { it.first.lowercase() to it.second.lowercase() } ?: emptyMap()
            val autocomplete = html["autocomplete"]?.split(' ') ?: emptyList()
            val tokens = hints + autocomplete
            val variation = node.inputType and InputType.TYPE_MASK_VARIATION
            val textInput = (node.inputType and InputType.TYPE_MASK_CLASS) == InputType.TYPE_CLASS_TEXT
            val password = tokens.any { it in listOf("password", "current-password", "new-password") } || html["type"] == "password" ||
                (textInput && variation in listOf(InputType.TYPE_TEXT_VARIATION_PASSWORD, InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD)) ||
                ((node.inputType and InputType.TYPE_MASK_CLASS) == InputType.TYPE_CLASS_NUMBER && variation == InputType.TYPE_NUMBER_VARIATION_PASSWORD)
            val role = when {
                tokens.any { it in listOf("cc-number", "creditcardnumber") } -> "cc-number"
                tokens.any { it in listOf("cc-csc", "creditcardsecuritycode") } -> "cc-csc"
                tokens.any { it in listOf("cc-exp", "creditcardexpirationdate") } -> "cc-exp"
                tokens.any { it in listOf("cc-name", "creditcardname") } -> "cc-name"
                tokens.any { it in listOf("otp", "one-time-code", "smsotpcode") } -> "otp"
                password -> "password"
                tokens.contains("username") -> "username"
                tokens.any { it in listOf("email", "emailaddress") } || html["type"] == "email" ||
                    (textInput && variation in listOf(InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS, InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS)) -> "email"
                tokens.any { it in listOf("phone", "phonenumber", "tel") } || html["type"] == "tel" -> "phone"
                else -> null
            }
            if (node.autofillId != null && node.autofillType == android.view.View.AUTOFILL_TYPE_TEXT) {
                if (role != null) {
                    form.fields.putIfAbsent(role, node)
                    if (node.isFocused) form.focusedRole = role
                }
                else if (fallbackUser == null && (node.className?.endsWith("EditText") == true || html["type"] == "text")) fallbackUser = node
            }
            for (i in 0 until node.childCount) visit(node.getChildAt(i), depth + 1)
        }
        for (i in 0 until structure.windowNodeCount) visit(structure.getWindowNodeAt(i).rootViewNode, 0)
        if (form.fields.containsKey("password") && !form.fields.containsKey("username")) {
            val user = form.fields.remove("email") ?: form.fields.remove("phone") ?: fallbackUser
            if (user != null) {
                form.fields["username"] = user
                if (user.isFocused) form.focusedRole = "username"
            }
        }
        return form
    }
    override fun onFillRequest(request: FillRequest, cancellationSignal: CancellationSignal, callback: FillCallback) {
        try {
            val structure = request.fillContexts.lastOrNull()?.structure ?: run { callback.onSuccess(null); return }
            if (structure.activityComponent.packageName == packageName) { callback.onSuccess(null); return }
            val form = inspect(structure)
            if (form.fields.isEmpty() || form.domains.size > 1 || cancellationSignal.isCanceled) { callback.onSuccess(null); return }
            val focus = form.focusedRole
            val requested = form.fields.filterKeys { role ->
                when {
                    focus == null -> true
                    focus.startsWith("cc-") -> role.startsWith("cc-")
                    focus in listOf("username", "password") -> role in listOf("username", "password")
                    else -> role == focus
                }
            }
            if (requested.isEmpty()) { callback.onSuccess(null); return }
            val session = FillSession(requested.mapValues { it.value.autofillId!! }, structure.activityComponent.packageName, form.domains.firstOrNull() ?: "")
            val token = AutofillSessions.put(session)
            cancellationSignal.setOnCancelListener { AutofillSessions.cancel(token) }
            if (cancellationSignal.isCanceled) return
            val intent = Intent(this, AutofillActivity::class.java).setAction("com.yixia.AUTOFILL").putExtra("session", token)
            val pending = PendingIntent.getActivity(this, token.hashCode(), intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_CANCEL_CURRENT)
            val presentation = RemoteViews(packageName, android.R.layout.simple_list_item_1).apply { setTextViewText(android.R.id.text1, getString(R.string.autofill_unlock_choose)) }
            val ids = session.fields.values.toTypedArray()
            @Suppress("DEPRECATION") val builder = FillResponse.Builder().setAuthentication(ids, pending.intentSender, presentation)
            loginSaveInfo(requested.mapValues { it.value.autofillId!! })?.let { builder.setSaveInfo(it) }
            callback.onSuccess(builder.build())
        } catch (_: Exception) { callback.onSuccess(null) }
    }
    override fun onSaveRequest(request: SaveRequest, callback: SaveCallback) {
        try {
            val structure = request.fillContexts.last().structure
            val form = inspect(structure)
            val password = form.fields["password"]?.autofillValue?.takeIf { it.isText }?.textValue?.toString()
            val user = form.fields["username"]?.autofillValue?.takeIf { it.isText }?.textValue?.toString() ?: ""
            if (user.isEmpty() || password.isNullOrEmpty() || password.length > 4096 || user.length > 4096 || form.domains.size > 1) { callback.onFailure(getString(R.string.autofill_no_account)); return }
            val token = AutofillSessions.putCapture(mapOf("type" to "capture", "username" to user, "password" to password,
                "package" to structure.activityComponent.packageName, "domain" to (form.domains.firstOrNull() ?: "")))
            val intent = Intent(this, AutofillActivity::class.java).setAction("com.yixia.SAVE").putExtra("session", token)
            val pending = PendingIntent.getActivity(this, token.hashCode(), intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_CANCEL_CURRENT)
            callback.onSuccess(pending.intentSender)
        } catch (_: Exception) { callback.onFailure(getString(R.string.autofill_save_manually)) }
    }
}
class AutofillActivity : MainActivity()
