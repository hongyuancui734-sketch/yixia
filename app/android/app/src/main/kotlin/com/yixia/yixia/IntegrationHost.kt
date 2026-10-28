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
    private var pending: Map<String, Any?>? = null
    private var expires = 0L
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
            catch (_: Exception) { result.error("integration", "System operation unavailable", null) }
        }
    }
    private fun queue(value: Map<String, Any?>) {
        (pending?.get("bytes") as? ByteArray)?.fill(0)
        pending = value
        expires = System.currentTimeMillis() + 5 * 60_000
        channel.invokeMethod("pendingAvailable", null)
        handler.postDelayed({ if (System.currentTimeMillis() >= expires) clearPending() }, 5 * 60_000)
    }
    private fun clearPending() { (pending?.get("bytes") as? ByteArray)?.fill(0); pending = null }
    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "consumePending" -> {
                if (System.currentTimeMillis() > expires) clearPending()
                result.success(pending)
                clearPending()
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
                if (loadReply != null) { result.error("busy", "File selection active", null); return }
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
                manager.dynamicShortcuts = listOf("new" to "记录资料", "security" to "验证码", "image" to "图片识别").map { (page, title) ->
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
                manager.createNotificationChannel(NotificationChannel("vault-status", "忆匣状态", NotificationManager.IMPORTANCE_LOW))
                val intent = PendingIntent.getActivity(activity, 20, Intent(activity, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
                manager.notify(1, NotificationCompat.Builder(activity, "vault-status").setSmallIcon(R.drawable.ic_yixia)
                    .setContentTitle("忆匣 · 私人信息保险箱").setContentText("点击打开；资料需解锁后查看。")
                    .setVisibility(NotificationCompat.VISIBILITY_SECRET).setContentIntent(intent).setAutoCancel(true).build())
                result.success(null)
            }
            "fill" -> {
                val session = AutofillSessions.take(fillToken ?: "") ?: throw IllegalStateException()
                val presentation = RemoteViews(activity.packageName, android.R.layout.simple_list_item_1).apply { setTextViewText(android.R.id.text1, "忆匣账号") }
                @Suppress("DEPRECATION") val builder = Dataset.Builder(presentation)
                session.username?.let { builder.setValue(it, AutofillValue.forText(call.argument<String>("username") ?: "")) }
                builder.setValue(session.password, AutofillValue.forText(call.argument<String>("password") ?: ""))
                val ids = listOfNotNull(session.username, session.password).toTypedArray()
                val response = FillResponse.Builder().addDataset(builder.build())
                    .setSaveInfo(android.service.autofill.SaveInfo.Builder(android.service.autofill.SaveInfo.SAVE_DATA_TYPE_PASSWORD, ids).build()).build()
                activity.setResult(Activity.RESULT_OK, Intent().putExtra(AutofillManager.EXTRA_AUTHENTICATION_RESULT, response))
                result.success(null)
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
                    } catch (_: Exception) { result.error("oauth", "Authorization incomplete", null) }
                }.addOnFailureListener { result.error("oauth", "Authorization unavailable", null) }
            }
            "gmailRevoke" -> {
                val email = call.argument<String>("email") ?: throw IllegalArgumentException()
                val request = RevokeAccessRequest.builder().setAccount(Account(email, "com.google")).setScopes(listOf(Scope(scope))).build()
                Identity.getAuthorizationClient(activity).revokeAccess(request).addOnSuccessListener { result.success(null) }
                    .addOnFailureListener { result.error("oauth", "Revocation failed", null) }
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
                queue(mapOf("type" to "autofill", "package" to session.packageName, "domain" to session.domain))
            }
            "com.yixia.SAVE" -> {
                val capture = AutofillSessions.capture(intent.getStringExtra("session") ?: "") ?: return
                queue(capture)
            }
            "com.yixia.SHORTCUT" -> {
                val page = intent.getStringExtra("page")
                if (page in listOf("new", "security", "image")) queue(mapOf("type" to "shortcut", "page" to page))
            }
            Intent.ACTION_SEND -> {
                if (intent.type?.startsWith("image/") == true) {
                    @Suppress("DEPRECATION") val uri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                    if (uri != null && uri.scheme == "content") readImage(uri)
                } else if (intent.type == "text/plain") {
                    val text = intent.getStringExtra(Intent.EXTRA_TEXT) ?: return
                    if (text.length <= 30000) queue(mapOf("type" to "text", "text" to text))
                }
            }
        }
        intent.removeExtra(Intent.EXTRA_TEXT); intent.removeExtra(Intent.EXTRA_STREAM)
    }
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
    private fun readImage(uri: Uri) {
        val bytes = readBytes(uri, 8 * 1024 * 1024)
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        if (options.outWidth <= 0 || options.outHeight <= 0 || options.outWidth.toLong() * options.outHeight > 32_000_000 || options.outMimeType !in listOf("image/jpeg", "image/png", "image/webp")) {
            bytes.fill(0); throw IllegalArgumentException()
        }
        queue(mapOf("type" to "image", "bytes" to bytes, "mime" to options.outMimeType))
    }
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode !in 7201..7205) return
        try {
            if (resultCode != Activity.RESULT_OK) { loadReply?.success(null); return }
            when (requestCode) {
                7201 -> cameraFile?.let { readImage(Uri.fromFile(it)) }
                7202 -> data?.data?.let { readImage(it) }
                7203 -> data?.data?.let {
                    val bytes = readBytes(it, 24 * 1024 * 1024)
                    if (loadReply != null) { loadReply!!.success(bytes); bytes.fill(0) }
                    else queue(mapOf("type" to "backup", "bytes" to bytes))
                }
                7204 -> data?.data?.let { uri ->
                    val bytes = exportBytes ?: throw IllegalStateException()
                    activity.contentResolver.openOutputStream(uri, "wt")!!.use { it.write(bytes); it.flush() }
                    queue(mapOf("type" to "notice", "text" to "加密备份已保存"))
                }
                7205 -> {
                    val auth = Identity.getAuthorizationClient(activity).getAuthorizationResultFromIntent(data)
                    require(auth.grantedScopes.contains(scope))
                    queue(mapOf("type" to "gmail", "email" to gmailEmail))
                }
            }
        } catch (_: Exception) {
            if (loadReply != null) loadReply!!.error("file", "Cannot read backup", null)
            else queue(mapOf("type" to "error", "text" to "操作未完成。图片限 8 MB、3200 万像素，备份限 24 MB；请检查文件或授权。"))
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
        loadReply?.error("cancelled", "Activity closed", null); loadReply = null
        handler.removeCallbacksAndMessages(null); channel.setMethodCallHandler(null)
    }
}
