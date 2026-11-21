package com.yixia.yixia

import com.yixia.yixia.webauthn.WebAuthnEngine as Engine
import java.security.MessageDigest
import org.json.JSONObject
import org.json.JSONArray

/** JSON adapter only; byte packing, key generation and signing are platform-independent. */
internal object CredentialWebAuthn {
    data class Client(val hash: ByteArray, val json: String?)
    fun client(request: JSONObject, origin: String, type: String, suppliedHash: ByteArray?): Client {
        val challenge = request.getString("challenge")
        require(Engine.decode(challenge).isNotEmpty())
        val original = request.optString("clientDataJSON").takeIf { it.isNotEmpty() }
        if (original != null) {
            val data = JSONObject(original)
            require(data.getString("type") == type && data.getString("challenge") == challenge &&
                data.getString("origin") == origin && !data.optBoolean("crossOrigin", false))
            val hash = Engine.hash(original.toByteArray(Charsets.UTF_8))
            require(suppliedHash == null || MessageDigest.isEqual(hash, suppliedHash))
            return Client(hash, original)
        }
        // A privileged browser owns its original clientDataJSON. Sign its hash verbatim;
        // do not substitute/reconstruct that JSON in the response.
        if (suppliedHash != null) { require(suppliedHash.size == 32); return Client(suppliedHash.copyOf(), null) }
        val json = JSONObject().put("type", type).put("challenge", challenge).put("origin", origin)
            .put("crossOrigin", false).toString()
        return Client(Engine.hash(json.toByteArray(Charsets.UTF_8)), json)
    }
    fun register(request: JSONObject, rp: String, origin: String, hash: ByteArray?): Map<String, Any> {
        val params = request.getJSONArray("pubKeyCredParams")
        require((0 until params.length()).any { params.getJSONObject(it).let { p ->
            p.optString("type") == "public-key" && p.optInt("alg") == -7 } })
        val selection = request.optJSONObject("authenticatorSelection")
        require(selection?.optString("authenticatorAttachment") != "cross-platform")
        val user = request.getJSONObject("user")
        val handle = user.getString("id"); require(Engine.decode(handle).size in 1..64)
        val c = client(request, origin, "webauthn.create", hash)
        val registration = Engine.register(rp)
        val response = JSONObject().put("attestationObject", Engine.encode(registration.attestation))
            .put("transports", JSONArray().put("internal")).put("publicKeyAlgorithm", -7)
            .put("publicKey", Engine.encode(registration.publicKey))
            .put("authenticatorData", Engine.encode(registration.authData))
        c.json?.let { response.put("clientDataJSON", Engine.encode(it.toByteArray(Charsets.UTF_8))) }
        val privateKey = try { Engine.encode(registration.privateKey) } finally { registration.privateKey.fill(0) }
        return mapOf("rpId" to rp, "userHandle" to handle, "credentialId" to Engine.encode(registration.id),
            "publicKey" to Engine.encode(registration.publicKey), "privateKey" to privateKey,
            "username" to user.getString("name"), "counter" to 0L,
            "response" to credential(Engine.encode(registration.id), response, true))
    }
    fun assertion(request: JSONObject, rp: String, origin: String, hash: ByteArray?, record: Map<String, Any?>): Map<String, Any> {
        require(record["rpId"] == rp)
        val id = record["credentialId"] as String
        val allowed = request.optJSONArray("allowCredentials")
        require(allowed == null || allowed.length() == 0 || (0 until allowed.length()).any {
            allowed.getJSONObject(it).let { a -> a.optString("type") == "public-key" && a.optString("id") == id } })
        val c = client(request, origin, "webauthn.get", hash)
        val count = Engine.nextCounter((record["counter"] as Number).toLong())
        // 0x1d = UP + UV + BE + BS; vault credentials participate in encrypted backup/sync.
        val auth = Engine.authenticatorData(rp, count, 0x1d)
        val privateBytes = Engine.decode(record["privateKey"] as String)
        val signature = try { Engine.sign(privateBytes, auth, c.hash) } finally { privateBytes.fill(0) }
        require(Engine.verify(Engine.decode(record["publicKey"] as String), auth, c.hash, signature))
        val response = JSONObject().put("authenticatorData", Engine.encode(auth)).put("signature", Engine.encode(signature))
            .put("userHandle", record["userHandle"])
        c.json?.let { response.put("clientDataJSON", Engine.encode(it.toByteArray(Charsets.UTF_8))) }
        return mapOf("counter" to count, "response" to credential(id, response, false))
    }
    private fun credential(id: String, response: JSONObject, created: Boolean): String = JSONObject()
        .put("id", id).put("rawId", id).put("type", "public-key").put("authenticatorAttachment", "platform")
        .put("clientExtensionResults", if (created) JSONObject().put("credProps", JSONObject().put("rk", true)) else JSONObject())
        .put("response", response).toString()
}
