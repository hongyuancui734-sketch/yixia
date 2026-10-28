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

internal data class FillSession(val username: AutofillId?, val password: AutofillId,
    val packageName: String, val domain: String, val created: Long = System.currentTimeMillis())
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
    @Synchronized fun putCapture(value: Map<String, Any?>): String {
        captures.clear()
        return UUID.randomUUID().toString().also { captures[it] = System.currentTimeMillis() to value }
    }
    @Synchronized fun capture(id: String): Map<String, Any?>? = captures.remove(id)?.takeIf { System.currentTimeMillis() - it.first <= 300_000 }?.second
}

/** Authenticated picker: no vault data is ever cached by this service. */
class YixiaAutofillService : AutofillService() {
    private data class Form(var user: AssistStructure.ViewNode? = null, var password: AssistStructure.ViewNode? = null,
        val domains: MutableSet<String> = mutableSetOf(), var count: Int = 0)
    private fun inspect(structure: AssistStructure): Form {
        val form = Form()
        fun visit(node: AssistStructure.ViewNode, depth: Int) {
            if (depth > 40 || ++form.count > 2000) return
            node.webDomain?.takeIf { it.length <= 255 }?.let { form.domains.add(it.lowercase()) }
            val hints = (node.autofillHints?.joinToString(" ") ?: "").lowercase()
            val html = node.htmlInfo?.attributes?.associate { it.first.lowercase() to it.second.lowercase() } ?: emptyMap()
            val input = node.inputType and InputType.TYPE_MASK_VARIATION
            val password = hints.contains("password") || html["type"] == "password" || html["autocomplete"]?.contains("password") == true ||
                input == InputType.TYPE_TEXT_VARIATION_PASSWORD || input == InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD ||
                ((node.inputType and InputType.TYPE_MASK_CLASS) == InputType.TYPE_CLASS_NUMBER && input == InputType.TYPE_NUMBER_VARIATION_PASSWORD)
            if (node.autofillId != null) {
                if (password && form.password == null) form.password = node
                else if (hints.contains("username") || hints.contains("email") || html["type"] == "email" || html["autocomplete"] == "username" ||
                    input == InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS || input == InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS) form.user = node
                else if (form.user == null && (node.className?.endsWith("EditText") == true || html["type"] == "text")) form.user = node
            }
            for (i in 0 until node.childCount) visit(node.getChildAt(i), depth + 1)
        }
        for (i in 0 until structure.windowNodeCount) visit(structure.getWindowNodeAt(i).rootViewNode, 0)
        return form
    }
    override fun onFillRequest(request: FillRequest, cancellationSignal: CancellationSignal, callback: FillCallback) {
        try {
            val structure = request.fillContexts.lastOrNull()?.structure ?: run { callback.onSuccess(null); return }
            if (structure.activityComponent.packageName == packageName) { callback.onSuccess(null); return }
            val form = inspect(structure)
            val password = form.password?.autofillId
            if (password == null || form.domains.size > 1 || cancellationSignal.isCanceled) { callback.onSuccess(null); return }
            val session = FillSession(form.user?.autofillId, password, structure.activityComponent.packageName, form.domains.firstOrNull() ?: "")
            val token = AutofillSessions.put(session)
            val intent = Intent(this, AutofillActivity::class.java).setAction("com.yixia.AUTOFILL").putExtra("session", token)
            val pending = PendingIntent.getActivity(this, token.hashCode(), intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_CANCEL_CURRENT)
            val presentation = RemoteViews(packageName, android.R.layout.simple_list_item_1).apply { setTextViewText(android.R.id.text1, "解锁忆匣并选择账号") }
            val ids = listOfNotNull(session.username, session.password).toTypedArray()
            @Suppress("DEPRECATION") val builder = FillResponse.Builder().setAuthentication(ids, pending.intentSender, presentation)
            builder.setSaveInfo(SaveInfo.Builder(SaveInfo.SAVE_DATA_TYPE_PASSWORD, ids).build())
            callback.onSuccess(builder.build())
        } catch (_: Exception) { callback.onSuccess(null) }
    }
    override fun onSaveRequest(request: SaveRequest, callback: SaveCallback) {
        try {
            val structure = request.fillContexts.last().structure
            val form = inspect(structure)
            val password = form.password?.autofillValue?.takeIf { it.isText }?.textValue?.toString()
            val user = form.user?.autofillValue?.takeIf { it.isText }?.textValue?.toString() ?: ""
            if (password.isNullOrEmpty() || password.length > 4096 || user.length > 4096 || form.domains.size > 1) { callback.onFailure("未找到可保存的账号"); return }
            val token = AutofillSessions.putCapture(mapOf("type" to "capture", "username" to user, "password" to password,
                "package" to structure.activityComponent.packageName, "domain" to (form.domains.firstOrNull() ?: "")))
            val intent = Intent(this, AutofillActivity::class.java).setAction("com.yixia.SAVE").putExtra("session", token)
            val pending = PendingIntent.getActivity(this, token.hashCode(), intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_CANCEL_CURRENT)
            callback.onSuccess(pending.intentSender)
        } catch (_: Exception) { callback.onFailure("请打开忆匣手动记录") }
    }
}
class AutofillActivity : MainActivity()
