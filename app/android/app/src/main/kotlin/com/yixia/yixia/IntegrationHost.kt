package com.yixia.yixia

import android.Manifest
import android.accounts.Account
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.BitmapFactory
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import android.provider.MediaStore
import android.provider.Settings
import android.service.autofill.Dataset
import android.service.autofill.FillResponse
import android.view.autofill.AutofillManager
import android.view.autofill.AutofillValue
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.google.android.gms.auth.api.identity.AuthorizationRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.auth.api.identity.RevokeAccessRequest
import com.google.android.gms.common.api.Scope
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID

/** Only bounded transient handoff data is held here. Nothing is written to SharedPreferences. */
class IntegrationHost(private val activity: MainActivity, engine: FlutterEngine) {
    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "com.yixia.yixia/integration")
    private val handler = Handler(Looper.getMainLooper())
    private data class Handoff(val value: Map<String, Any?>, val expires: Long)
    private val pending = java.util.ArrayDeque<Handoff>()
    companion object {
        // Process memory only, references only. A process restart drops an
        // unanswered question; delivery must never become a success signal.
        private var loginReceipt: Handoff? = null
    }
    private var exportBytes: ByteArray? = null
    private var cameraFile: File? = null
    private var loadReply: MethodChannel.Result? = null
    private var gmailEmail = ""
    private var fillToken: String? = null
    private val clipboard = activity.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    private var clipLabel: String? = null
    private var clipExpiry = 0L
    private val scope = "https://www.googleapis.com/auth/gmail.readonly"
    init {
        // Clean crash remnants from previous camera requests; no long-term image storage.
        File(activity.cacheDir, "capture").listFiles()?.forEach { it.delete() }
        channel.setMethodCallHandler { call, result ->
            try { handle(call, result) }
            catch (_: Exception) { result.error("integration", activity.getString(R.string.integration_unavailable), null) }
        }
    }
    private fun expirePending() {
        loginReceipt?.let {
            if (it.expires > System.currentTimeMillis()) pending.addLast(it)
        }
        loginReceipt = null
        while (pending.isNotEmpty() && pending.first().expires <= System.currentTimeMillis()) {
            (pending.removeFirst().value["bytes"] as? ByteArray)?.fill(0)
        }
    }
    private fun queue(value: Map<String, Any?>) {
        expirePending()
        // Keep the active handoff intact; never silently replace another draft.
        if (pending.size >= 8) {
            (value["bytes"] as? ByteArray)?.fill(0)
            android.widget.Toast.makeText(activity, R.string.handoff_queue_full, android.widget.Toast.LENGTH_LONG).show()
            return
        }
        pending.addLast(Handoff(value + ("handoffId" to UUID.randomUUID().toString()), System.currentTimeMillis() + 5 * 60_000))
        channel.invokeMethod("pendingAvailable", null)
        handler.postDelayed({ expirePending() }, 5 * 60_000)
    }
    private fun clearPending() {
        while (pending.isNotEmpty()) (pending.removeFirst().value["bytes"] as? ByteArray)?.fill(0)
    }
    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "dial" -> {
                val phone = (call.argument<String>("phone") ?: throw IllegalArgumentException()).replace(Regex("[\\s()-]"), "")
                require(Regex("\\+?[0-9]{3,20}").matches(phone))
                activity.startActivity(Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", phone, null)))
                result.success(null)
            }
            "openWebsite" -> {
                val uri = Uri.parse(call.argument<String>("url") ?: throw IllegalArgumentException())
                require(uri.scheme in listOf("http", "https") && !uri.host.isNullOrBlank() && uri.userInfo == null)
                activity.startActivity(Intent(Intent.ACTION_VIEW, uri).addCategory(Intent.CATEGORY_BROWSABLE))
                result.success(null)
            }
            "consumePending" -> {
                expirePending()
                result.success(pending.peekFirst()?.value)
            }
            "acknowledgePending" -> {
                expirePending()
                if (pending.peekFirst()?.value?.get("handoffId") == call.argument<String>("handoffId")) {
                    (pending.removeFirst().value["bytes"] as? ByteArray)?.fill(0)
                }
                result.success(pending.isNotEmpty())
            }
            "pickImage" -> {
                if (call.argument<Boolean>("camera") == true) {
                    val directory = File(activity.cacheDir, "capture").apply { mkdirs() }
                    cameraFile = File.createTempFile("image-", ".jpg", directory)
                    val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.files", cameraFile!!)
                    val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).putExtra(MediaStore.EXTRA_OUTPUT, uri)
                        .addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    intent.clipData = ClipData.newRawUri("capture", uri)
                    activity.startActivityForResult(intent, 7201)
                } else {
                    activity.startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).setType("image/*")
                        .addCategory(Intent.CATEGORY_OPENABLE), 7202)
                }
                result.success(null)
            }
            "importFile", "loadBackup" -> {
                if (loadReply != null) { result.error("busy", activity.getString(R.string.file_selection_active), null); return }
                activity.startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*")
                    .addCategory(Intent.CATEGORY_OPENABLE), 7203)
                if (call.method == "loadBackup") loadReply = result else result.success(null)
            }
            "exportFile" -> {
                exportBytes?.fill(0)
                exportBytes = call.argument<ByteArray>("bytes")!!.also { require(it.size <= 24 * 1024 * 1024) }
                activity.startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).setType("application/octet-stream")
                    .addCategory(Intent.CATEGORY_OPENABLE).putExtra(Intent.EXTRA_TITLE, "yixia-${System.currentTimeMillis()}.yxb"), 7204)
                result.success(null)
            }
            "autofillSettings" -> {
                activity.startActivity(Intent(Settings.ACTION_REQUEST_SET_AUTOFILL_SERVICE, Uri.parse("package:${activity.packageName}")))
                result.success(null)
            }
            "shortcuts" -> {
                val manager = activity.getSystemService(ShortcutManager::class.java)
                manager.dynamicShortcuts = listOf("new" to activity.getString(R.string.shortcut_new), "security" to activity.getString(R.string.shortcut_security), "image" to activity.getString(R.string.shortcut_image)).map { (page, title) ->
                    ShortcutInfo.Builder(activity, page).setShortLabel(title).setIcon(Icon.createWithResource(activity, R.drawable.ic_yixia))
                        .setIntent(Intent(activity, MainActivity::class.java).setAction("com.yixia.SHORTCUT").putExtra("page", page)).build()
                }
                result.success(null)
            }
            "notify" -> {
                if (Build.VERSION.SDK_INT >= 33 && ContextCompat.checkSelfPermission(activity, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                    activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7301)
                    result.success(null); return
                }
                val manager = activity.getSystemService(NotificationManager::class.java)
                manager.createNotificationChannel(NotificationChannel("vault-status", activity.getString(R.string.notification_channel_status), NotificationManager.IMPORTANCE_LOW))
                val intent = PendingIntent.getActivity(activity, 20, Intent(activity, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
                manager.notify(1, NotificationCompat.Builder(activity, "vault-status").setSmallIcon(R.drawable.ic_yixia)
                    .setContentTitle(activity.getString(R.string.notification_title)).setContentText(activity.getString(R.string.notification_open))
                    .setVisibility(NotificationCompat.VISIBILITY_SECRET).setContentIntent(intent).setAutoCancel(true).build())
                result.success(null)
            }
            "fill" -> {
                val session = AutofillSessions.take(fillToken ?: "") ?: throw IllegalStateException()
                val presentation = RemoteViews(activity.packageName, android.R.layout.simple_list_item_1).apply { setTextViewText(android.R.id.text1, activity.getString(R.string.autofill_account)) }
                @Suppress("DEPRECATION") val builder = Dataset.Builder(presentation)
                val values = call.argument<Map<String, String>>("fields") ?: emptyMap()
                require(values.isNotEmpty() && values.size <= 12 && values.values.all { it.length <= 4096 })
                var count = 0
                for ((role, id) in session.fields) {
                    val value = values[role] ?: continue
                    if (value.isEmpty()) continue
                    builder.setValue(id, AutofillValue.forText(value))
                    count++
                }
                require(count > 0)
                val responseBuilder = FillResponse.Builder().addDataset(builder.build())
                loginSaveInfo(session.fields)?.let { responseBuilder.setSaveInfo(it) }
                val response = responseBuilder.build()
                activity.setResult(Activity.RESULT_OK, Intent().putExtra(AutofillManager.EXTRA_AUTHENTICATION_RESULT, response))
                val refs = call.argument<Map<String, Any?>>("references")
                val itemId = refs?.get("itemId") as? String
                val fields = refs?.get("fields") as? Map<*, *>
                val links = session.fields.keys.mapNotNull { role ->
                    val field = fields?.get(role) as? String
                    if (values[role].isNullOrEmpty() || field.isNullOrEmpty() || field.length > 100) null
                    else mapOf("itemId" to itemId, "fieldKey" to field, "role" to role,
                        "packageAppId" to session.packageName, "domain" to session.domain)
                }
                loginReceipt = if (itemId != null && Regex("[a-f0-9]{32}").matches(itemId) && links.isNotEmpty())
                    Handoff(mapOf("type" to "autofillConfirmation", "handoffId" to UUID.randomUUID().toString(), "links" to links), System.currentTimeMillis() + 5 * 60_000)
                    else null
                result.success(mapOf("status" to "delivered"))
                activity.finish()
            }
            "copySecure" -> {
                val text = call.argument<String>("text") ?: ""
                require(text.length <= 65536)
                val label = "yixia-${UUID.randomUUID()}"
                clipLabel = label; clipExpiry = System.currentTimeMillis() + 30_000
                val clip = ClipData.newPlainText(label, text)
                clip.description.extras = PersistableBundle().apply { putBoolean("android.content.extra.IS_SENSITIVE", true) }
                clipboard.setPrimaryClip(clip)
                handler.postDelayed({ if (clipLabel == label) clearClipboard() }, 30_000)
                result.success(null)
            }
            "clearClipboard" -> { clearClipboard(); result.success(null) }
            "gmailAuthorize" -> {
                val email = call.argument<String>("email") ?: throw IllegalArgumentException()
                require(email.length < 320 && email.contains('@'))
                val request = AuthorizationRequest.builder().setAccount(Account(email, "com.google")).setRequestedScopes(listOf(Scope(scope))).build()
                Identity.getAuthorizationClient(activity).authorize(request).addOnSuccessListener { auth ->
                    try {
                        if (auth.hasResolution()) {
                            gmailEmail = email
                            activity.startIntentSenderForResult(auth.pendingIntent!!.intentSender, 7205, null, 0, 0, 0)
                            result.success(mapOf("pending" to true))
                        } else {
                            require(auth.grantedScopes.contains(scope) && !auth.accessToken.isNullOrEmpty())
                            result.success(mapOf("token" to auth.accessToken))
                        }
                    } catch (_: Exception) { result.error("oauth", activity.getString(R.string.gmail_authorization_incomplete), null) }
                }.addOnFailureListener { result.error("oauth", activity.getString(R.string.gmail_authorization_unavailable), null) }
            }
            "gmailRevoke" -> {
                val email = call.argument<String>("email") ?: throw IllegalArgumentException()
                val request = RevokeAccessRequest.builder().setAccount(Account(email, "com.google")).setScopes(listOf(Scope(scope))).build()
                Identity.getAuthorizationClient(activity).revokeAccess(request).addOnSuccessListener { result.success(null) }
                    .addOnFailureListener { result.error("oauth", activity.getString(R.string.gmail_revocation_failed), null) }
            }
            else -> result.notImplemented()
        }
    }
    fun receive(intent: Intent?) {
        if (intent == null) return
        when (intent.action) {
            "com.yixia.AUTOFILL" -> {
                val token = intent.getStringExtra("session") ?: return
                val session = AutofillSessions.peek(token) ?: return
                fillToken = token
                queue(mapOf("type" to "autofill", "package" to session.packageName, "domain" to session.domain, "roles" to session.fields.keys.toList()))
            }
            "com.yixia.SAVE" -> {
                val capture = AutofillSessions.capture(intent.getStringExtra("session") ?: "") ?: return
                queue(capture + ("sourceApp" to applicationName(capture["package"] as? String ?: "")))
            }
            "com.yixia.SHORTCUT" -> {
                val page = intent.getStringExtra("page")
                if (page in listOf("new", "security", "image")) queue(mapOf("type" to "shortcut", "page" to page))
            }
            Intent.ACTION_PROCESS_TEXT -> {
                val text = intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)?.toString() ?: return
                if (text.length <= 30000) queue(sharedText(intent, text))
            }
            Intent.ACTION_SEND -> {
                if (intent.type?.startsWith("image/") == true) {
                    @Suppress("DEPRECATION") val uri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                    if (uri != null && uri.scheme == "content") readImage(uri)
                } else if (intent.type == "text/plain") {
                    val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString() ?: return
                    if (text.length <= 30000) queue(sharedText(intent, text))
                }
            }
        }
        intent.removeExtra(Intent.EXTRA_TEXT); intent.removeExtra(Intent.EXTRA_STREAM)
        intent.removeExtra(Intent.EXTRA_PROCESS_TEXT)
    }
    private fun sharedText(intent: Intent, text: String): Map<String, Any?> {
        // Source is a user-visible suggestion, not an authenticated domain claim.
        val source = activity.callingPackage ?: activity.referrer?.takeIf { it.scheme == "android-app" }?.host ?: ""
        val name = applicationName(source)
        return mapOf("type" to "text", "text" to text, "package" to source, "sourceApp" to name,
            "title" to intent.getCharSequenceExtra(Intent.EXTRA_SUBJECT)?.toString())
    }
    private fun applicationName(source: String): String = if (source.isEmpty()) "" else try {
            @Suppress("DEPRECATION")
            activity.packageManager.getApplicationLabel(activity.packageManager.getApplicationInfo(source, 0)).toString()
        } catch (_: Exception) { source }
    private fun readBytes(uri: Uri, limit: Int): ByteArray {
        require(uri.scheme == "content" || (uri.scheme == "file" && uri.path == cameraFile?.absolutePath))
        return activity.contentResolver.openInputStream(uri)!!.use { stream ->
            val output = java.io.ByteArrayOutputStream()
            val buffer = ByteArray(8192)
            while (true) {
                val count = stream.read(buffer); if (count < 0) break
                require(output.size() + count <= limit)
                output.write(buffer, 0, count)
            }
            output.toByteArray()
        }
    }
    private fun readImage(uri: Uri, requested: Boolean = false) {
        val bytes = readBytes(uri, 8 * 1024 * 1024)
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        if (options.outWidth <= 0 || options.outHeight <= 0 || options.outWidth.toLong() * options.outHeight > 32_000_000 || options.outMimeType !in listOf("image/jpeg", "image/png", "image/webp")) {
            bytes.fill(0); throw IllegalArgumentException()
        }
        queue(mapOf("type" to "image", "bytes" to bytes, "mime" to options.outMimeType, "requested" to requested))
    }
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode !in 7201..7205) return
        try {
            if (resultCode != Activity.RESULT_OK) { loadReply?.success(null); return }
            when (requestCode) {
                7201 -> cameraFile?.let { readImage(Uri.fromFile(it), requested = true) }
                7202 -> data?.data?.let { readImage(it, requested = true) }
                7203 -> data?.data?.let {
                    val bytes = readBytes(it, 24 * 1024 * 1024)
                    if (loadReply != null) { loadReply!!.success(bytes); bytes.fill(0) }
                    else queue(mapOf("type" to "backup", "bytes" to bytes))
                }
                7204 -> data?.data?.let { uri ->
                    val bytes = exportBytes ?: throw IllegalStateException()
                    activity.contentResolver.openOutputStream(uri, "wt")!!.use { it.write(bytes); it.flush() }
                    queue(mapOf("type" to "notice", "text" to activity.getString(R.string.backup_saved)))
                }
                7205 -> {
                    val auth = Identity.getAuthorizationClient(activity).getAuthorizationResultFromIntent(data)
                    require(auth.grantedScopes.contains(scope))
                    queue(mapOf("type" to "gmail", "email" to gmailEmail))
                }
            }
        } catch (_: Exception) {
            if (loadReply != null) loadReply!!.error("file", activity.getString(R.string.backup_read_failed), null)
            else queue(mapOf("type" to "error", "text" to activity.getString(R.string.integration_file_failed)))
        } finally {
            if (requestCode == 7203) loadReply = null
            if (requestCode == 7204) { exportBytes?.fill(0); exportBytes = null }
            if (requestCode == 7201) { cameraFile?.delete(); cameraFile = null }
        }
    }
    fun clearClipboard() {
        try {
            if (clipLabel != null && clipboard.primaryClipDescription?.label?.toString() == clipLabel) {
                if (Build.VERSION.SDK_INT >= 28) clipboard.clearPrimaryClip() else clipboard.setPrimaryClip(ClipData.newPlainText("", ""))
            }
        } catch (_: Exception) { /* Clipboard access may be restricted in background. */ }
        clipLabel = null
    }
    fun resume() { if (System.currentTimeMillis() >= clipExpiry) clearClipboard() }
    fun destroy() {
        clearClipboard(); clearPending(); exportBytes?.fill(0); cameraFile?.delete()
        loadReply?.error("cancelled", activity.getString(R.string.activity_closed), null); loadReply = null
        handler.removeCallbacksAndMessages(null); channel.setMethodCallHandler(null)
    }
}
