package com.yixia.yixia

import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.credentials.*
import androidx.credentials.exceptions.*
import androidx.credentials.provider.*
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.util.concurrent.Executors

/** Exists per Activity. Framework requests and crypto responses are never accepted from share intents. */
internal class CredentialHost(private val activity: MainActivity, engine: FlutterEngine) {
    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "com.yixia.yixia/credentials")
    private val worker = Executors.newSingleThreadExecutor()
    private val origin = CredentialOrigin(activity)
    private val session = if (activity is CredentialActivity) CredentialSessions.take(activity.intent) else null
    private val create = if (session?.mode == "create") PendingIntentHandler.retrieveProviderCreateCredentialRequest(activity.intent) else null
    private val get = if (session?.mode == "get") PendingIntentHandler.retrieveProviderGetCredentialRequest(activity.intent) else null
    private var descriptors: List<Map<String, Any?>>? = null
    private var response: String? = null
    @Volatile private var finished = false
    @Volatile private var epoch = 0
    init {
        if (activity is CredentialActivity) setCancellation()
        channel.setMethodCallHandler { call, result ->
            if (call.method == "status") {
                val manager = if (Build.VERSION.SDK_INT >= 34)
                    activity.getSystemService(android.credentials.CredentialManager::class.java) else null
                val enabled = manager?.isEnabledCredentialProviderService(
                    ComponentName(activity, YixiaCredentialProviderService::class.java)) == true
                result.success(mapOf("supported" to (Build.VERSION.SDK_INT >= 34), "enabled" to enabled))
            } else if (call.method == "acquire") {
                worker.execute {
                    try {
                        activity.awaitCredentialVault()
                        activity.runOnUiThread { result.success(null) }
                    } catch (_: Exception) {
                        activity.runOnUiThread { result.error("credential_lock", activity.getString(R.string.credential_failed), null) }
                    }
                }
            } else if (call.method == "settings") {
                if (Build.VERSION.SDK_INT >= 34) activity.startActivity(Intent(android.provider.Settings.ACTION_CREDENTIAL_PROVIDER)
                    .setData(Uri.parse("package:${activity.packageName}")))
                result.success(null)
            } else if (call.method == "cancel") {
                setCancellation(); locked(); finished = true; activity.finish(); result.success(null)
            } else if (call.method == "pending" && (session == null || finished)) result.success(null)
            else if (session == null || finished) result.error("credential_expired", activity.getString(R.string.credential_failed), null)
            else {
                val version = epoch
                worker.execute {
                try {
                    checkCurrent(version)
                    val value = handle(call, version)
                    activity.runOnUiThread {
                        if (!activity.isDestroyed) {
                            if (epoch == version) result.success(value)
                            else result.error("credential_expired", activity.getString(R.string.credential_failed), null)
                        }
                    }
                } catch (_: Exception) {
                    synchronized(this) { response = null }
                    val rejected = Intent()
                    if (session?.mode == "create") PendingIntentHandler.setCreateCredentialException(
                        rejected, CreateCredentialUnknownException(activity.getString(R.string.credential_failed)))
                    else PendingIntentHandler.setGetCredentialException(
                        rejected, GetCredentialUnknownException(activity.getString(R.string.credential_failed)))
                    finish(rejected, version)
                    activity.runOnUiThread {
                        result.error("credential_rejected", activity.getString(R.string.credential_failed), null)
                    }
                }
                }
            }
        }
    }
    private fun checkCurrent(version: Int) { check(epoch == version && !finished) }
    private fun options(version: Int): List<Map<String, Any?>> {
        activity.awaitCredentialVault()
        descriptors?.let { return it }
        val s = session ?: error("session")
        val info = when(s.mode) { "enumerate" -> s.begin?.callingAppInfo; "get" -> get?.callingAppInfo; else -> create?.callingAppInfo } ?: error("caller")
        val list = if (s.mode == "enumerate") s.begin!!.beginGetCredentialOptions.mapNotNull { o ->
            when(o) {
                is BeginGetPasswordOption -> password(o.id, info, o.allowedUserIds)
                is BeginGetPublicKeyCredentialOption -> publicKey(o.id, info, JSONObject(o.requestJson), false)
                else -> null
            }
        } else if (s.mode == "get") get!!.credentialOptions.mapNotNull { o ->
            when(o) {
                is GetPasswordOption -> password(s.optionId!!, info, o.allowedUserIds)
                is GetPublicKeyCredentialOption -> publicKey(s.optionId!!, info, JSONObject(o.requestJson), false)
                else -> null
            }
        } else listOf(when (val r = create!!.callingRequest) {
            is CreatePasswordRequest -> password("create", info, emptySet()) + mapOf("username" to r.id, "password" to r.password)
            is CreatePublicKeyCredentialRequest -> publicKey("create", info, JSONObject(r.requestJson), true)
            else -> error("type")
        })
        require(list.isNotEmpty())
        synchronized(this) { checkCurrent(version); descriptors = list }
        return list
    }
    private fun password(id: String, info: CallingAppInfo, allowed: Set<String>): Map<String, Any?> = mapOf(
        "id" to id, "type" to "password", "package" to info.packageName,
        "origin" to origin.passwordOrigin(info), "allowedUsers" to allowed.toList())
    private fun publicKey(id: String, info: CallingAppInfo, json: JSONObject, creating: Boolean): Map<String, Any?> {
        val rp = if (creating) json.getJSONObject("rp").getString("id") else json.getString("rpId")
        val verified = origin.resolve(info, rp)
        val allow = json.optJSONArray(if (creating) "excludeCredentials" else "allowCredentials")
        val ids = (0 until (allow?.length() ?: 0)).map { i ->
            allow!!.getJSONObject(i).let { require(it.getString("type") == "public-key"); it.getString("id") } }
        return mapOf("id" to id, "type" to "public-key", "rpId" to rp, "origin" to verified,
            "package" to info.packageName, "credentialIds" to ids,
            "username" to if (creating) json.getJSONObject("user").getString("name") else "")
    }
    private fun handle(call: MethodCall, version: Int): Any? {
        val s = session!!
        require(android.os.SystemClock.elapsedRealtime() - s.created <= 300_000)
        return when(call.method) {
            "pending" -> mapOf("mode" to s.mode, "itemId" to s.itemId, "options" to options(version))
            "enumerate" -> {
                require(s.mode == "enumerate")
                val opts = options(version).associateBy { it["id"] }
                val builder = BeginGetCredentialResponse.Builder()
                val entries = call.argument<List<Map<String, Any?>>>("entries") ?: emptyList()
                require(entries.size <= 500)
                for (entry in entries) {
                    val id = entry["optionId"] as String
                    require(opts.containsKey(id))
                    val o = s.begin!!.beginGetCredentialOptions.single { it.id == id }
                    val itemId = entry["itemId"] as String
                    require(Regex("[0-9a-f]{32}").matches(itemId))
                    val pending = CredentialSessions.launch(activity, CredentialSessions.Session("get", itemId = itemId, optionId = id))
                    val name = entry["username"] as String
                    when(o) {
                        is BeginGetPasswordOption -> builder.addCredentialEntry(PasswordCredentialEntry.Builder(activity, name, pending, o).build())
                        is BeginGetPublicKeyCredentialOption -> builder.addCredentialEntry(PublicKeyCredentialEntry.Builder(activity, name, pending, o).build())
                    }
                }
                val intent = Intent(); PendingIntentHandler.setBeginGetCredentialResponse(intent, builder.build())
                finish(intent, version); null
            }
            "prepare" -> {
                require(response == null && s.mode != "enumerate")
                val option = options(version).single()
                require(option["type"] == "public-key")
                val rp = option["rpId"] as String; val site = option["origin"] as String
                val prepared = if (s.mode == "create") {
                    val r = create!!.callingRequest as CreatePublicKeyCredentialRequest
                    require(r.clientDataHash == null || origin.delegated(create.callingAppInfo) != null)
                    CredentialWebAuthn.register(JSONObject(r.requestJson), rp, site, r.clientDataHash)
                } else {
                    val r = get!!.credentialOptions.single() as GetPublicKeyCredentialOption
                    require(r.clientDataHash == null || origin.delegated(get.callingAppInfo) != null)
                    val record = call.argument<Map<String, Any?>>("record")!!
                    CredentialWebAuthn.assertion(JSONObject(r.requestJson), rp, site, r.clientDataHash, record)
                }
                synchronized(this) { checkCurrent(version); response = prepared["response"] as String }
                prepared.filterKeys { it != "response" }
            }
            "complete" -> {
                require(s.mode != "enumerate")
                val option = options(version).single()
                val intent = Intent()
                if (s.mode == "create") {
                    val r = if (option["type"] == "password") CreatePasswordResponse() else CreatePublicKeyCredentialResponse(response ?: error("prepare"))
                    PendingIntentHandler.setCreateCredentialResponse(intent, r)
                } else {
                    val credential = if (option["type"] == "password") PasswordCredential(call.argument<String>("username")!!, call.argument<String>("password")!!)
                        else PublicKeyCredential(response ?: error("prepare"))
                    PendingIntentHandler.setGetCredentialResponse(intent, GetCredentialResponse(credential))
                }
                response = null; finish(intent, version); null
            }
            else -> error("method")
        }
    }
    private fun finish(intent: Intent, version: Int) {
        activity.runOnUiThread {
            synchronized(this) {
                if (epoch != version || finished || activity.isDestroyed) return@runOnUiThread
                finished = true; response = null; descriptors = null
                activity.setResult(Activity.RESULT_OK, intent); activity.finish()
            }
        }
    }
    private fun setCancellation() {
        if (activity !is CredentialActivity) return
        val intent = Intent()
        if (session?.mode == "create") PendingIntentHandler.setCreateCredentialException(intent, CreateCredentialCancellationException())
        else PendingIntentHandler.setGetCredentialException(intent, GetCredentialCancellationException())
        activity.setResult(Activity.RESULT_OK, intent)
    }
    @Synchronized fun locked() { epoch++; response = null; descriptors = null }
    fun destroy() { locked(); finished = true; channel.setMethodCallHandler(null); worker.shutdownNow() }
}
