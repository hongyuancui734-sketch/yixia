package com.yixia.yixia

import android.content.Context
import androidx.credentials.provider.CallingAppInfo
import com.yixia.yixia.webauthn.RelyingPartyPolicy
import com.yixia.yixia.webauthn.WebAuthnEngine
import java.net.URL
import java.security.MessageDigest
import javax.net.ssl.HttpsURLConnection
import org.json.JSONObject

/** Framework calling-app identity + pinned privileged allowlist + HTTPS Digital Asset Links. */
internal class CredentialOrigin(private val context: Context) {
    private val policy by lazy { RelyingPartyPolicy(context.assets.open("public_suffix_list.dat")
        .bufferedReader().use { it.readText() }) }
    private val allowlist by lazy { context.assets.open("credential_privileged_apps.json")
        .bufferedReader().use { it.readText() } }
    fun delegated(info: CallingAppInfo): String? = info.getOrigin(allowlist)
    fun resolve(info: CallingAppInfo, rpId: String): String {
        require(policy.validRp(rpId))
        val origin = delegated(info)
        if (origin != null) { policy.validateWeb(rpId, origin); return origin }
        val certs = info.signingInfo.apkContentsSigners.map {
            MessageDigest.getInstance("SHA-256").digest(it.toByteArray())
        }
        require(certs.isNotEmpty())
        val connection = URL("https://$rpId/.well-known/assetlinks.json").openConnection() as HttpsURLConnection
        connection.instanceFollowRedirects = false
        connection.connectTimeout = 8000; connection.readTimeout = 8000
        val body = try {
            require(connection.responseCode == 200)
            connection.inputStream.use { stream ->
                val data = stream.readNBytes(262145); require(data.size <= 262144)
                String(data, Charsets.UTF_8)
            }
        } finally { connection.disconnect() }
        val statements = org.json.JSONArray(body)
        val accepted = mutableSetOf<String>()
        for (i in 0 until statements.length()) {
            val entry = statements.getJSONObject(i)
            val relations = entry.optJSONArray("relation") ?: continue
            if (!(0 until relations.length()).any { relations.getString(it) == "delegate_permission/common.get_login_creds" }) continue
            val target = entry.optJSONObject("target") ?: continue
            if (target.optString("namespace") != "android_app" || target.optString("package_name") != info.packageName) continue
            val fingerprints = target.optJSONArray("sha256_cert_fingerprints") ?: continue
            for (j in 0 until fingerprints.length()) accepted.add(fingerprints.getString(j).uppercase())
        }
        require(certs.all { cert -> cert.joinToString(":") { "%02X".format(it) } in accepted })
        return "android:apk-key-hash:" + WebAuthnEngine.encode(certs.first())
    }
    fun passwordOrigin(info: CallingAppInfo): String? {
        val origin = delegated(info) ?: return null
        val uri = java.net.URI(origin)
        val rp = RelyingPartyPolicy.host(uri.host ?: error("origin"))
        policy.validateWeb(rp, origin)
        return origin
    }
}
