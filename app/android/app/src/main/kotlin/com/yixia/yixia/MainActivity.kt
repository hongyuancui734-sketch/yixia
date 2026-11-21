package com.yixia.yixia

import android.os.Build
import android.os.Bundle
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.util.Base64
import android.view.WindowManager
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.KeyStore
import java.security.UnrecoverableKeyException
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

open class MainActivity : FlutterFragmentActivity() {
    companion object {
        private val vaultActivities = java.util.Collections.newSetFromMap(java.util.WeakHashMap<MainActivity, Boolean>())
        // Separate Flutter engines must not overwrite each other's whole-vault
        // snapshots. A CM handoff first destroys all other unlocked repositories.
        fun acquireCredentialVault(owner: MainActivity): java.util.concurrent.CompletableFuture<Void> {
            val waits = vaultActivities.filter { it !== owner }.map { other ->
                val wait = java.util.concurrent.CompletableFuture<Void>()
                other.channel?.invokeMethod("lock", null, object : MethodChannel.Result {
                    override fun success(value: Any?) { wait.complete(null) }
                    override fun error(code: String, message: String?, details: Any?) { wait.completeExceptionally(IllegalStateException("lock")) }
                    override fun notImplemented() { wait.completeExceptionally(IllegalStateException("lock")) }
                }) ?: wait.complete(null)
                wait
            }
            return java.util.concurrent.CompletableFuture.allOf(*waits.toTypedArray())
        }
    }
    private var credentialLease = java.util.concurrent.CompletableFuture.completedFuture<Void>(null)
    fun awaitCredentialVault() { credentialLease.get(10, java.util.concurrent.TimeUnit.SECONDS) }

    private var integration: IntegrationHost? = null
    private var credentials: CredentialHost? = null
    private var initialIntentReceived = false
    private var channel: MethodChannel? = null
    private var pending: MethodChannel.Result? = null
    private var prompt: BiometricPrompt? = null
    private var pendingBytes: ByteArray? = null
    private var protectScreen = true
    private val aliasPattern = Regex("yixia\\.[0-9a-f]{32}\\.(password|biometric-[0-9a-f]{32})")

    override fun onCreate(savedInstanceState: Bundle?) {
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        super.onCreate(savedInstanceState)
        receiveInitialIntent()
    }

    private fun receiveInitialIntent() {
        if (!initialIntentReceived && integration != null) {
            initialIntentReceived = true
            integration?.receive(intent)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        integration = IntegrationHost(this, flutterEngine)
        if (this is CredentialActivity) credentialLease = acquireCredentialVault(this)
        vaultActivities.add(this)
        credentials = CredentialHost(this, flutterEngine)
        receiveInitialIntent()
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.yixia.yixia/security")
        channel!!.setMethodCallHandler { call, result ->
            try { handle(call, result) }
            catch (error: Exception) { securityError(result, error, call.argument<Boolean>("biometric") == true) }
            finally {
                if (call.method == "wrap") {
                    call.argument<ByteArray>("data")?.fill(0)
                }
            }
        }
    }

    private fun securityError(result: MethodChannel.Result, error: Exception, biometric: Boolean) {
        // Fixed event codes only: never expose aliases, platform messages or key material.
        val code = if (!biometric) "device_key" else when (error) {
            is KeyPermanentlyInvalidatedException, is UnrecoverableKeyException -> "biometric_invalidated"
            else -> "biometric_key"
        }
        android.util.Log.w("YixiaSecurity", code)
        result.error(code, getString(R.string.security_key_unavailable), null)
    }

    private fun keyStore(): KeyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
    private fun alias(call: MethodCall): String {
        val value = call.argument<String>("alias") ?: throw IllegalArgumentException()
        require(aliasPattern.matches(value))
        return value
    }

    private fun key(alias: String, create: Boolean, biometric: Boolean): SecretKey {
        val store = keyStore()
        if (store.containsAlias(alias)) return store.getKey(alias, null) as SecretKey
        if (!create) throw UnrecoverableKeyException()
        val spec = KeyGenParameterSpec.Builder(alias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setKeySize(256)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setRandomizedEncryptionRequired(true)
        if (biometric) {
            spec.setUserAuthenticationRequired(true)
            spec.setInvalidatedByBiometricEnrollment(true)
            if (Build.VERSION.SDK_INT >= 30) {
                spec.setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)
            } else {
                @Suppress("DEPRECATION")
                spec.setUserAuthenticationValidityDurationSeconds(-1)
            }
        }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
            init(spec.build())
            generateKey()
        }
    }

    private fun available(): Boolean = BiometricManager.from(this).canAuthenticate(
        BiometricManager.Authenticators.BIOMETRIC_STRONG) == BiometricManager.BIOMETRIC_SUCCESS

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "directory" -> {
                val directory = File(noBackupFilesDir, "vault-v1")
                require(directory.exists() || directory.mkdirs())
                result.success(directory.absolutePath)
            }
            "biometricAvailable" -> result.success(available())
            "protectScreen" -> {
                protectScreen = call.argument<Boolean>("enabled") != false
                updateScreenFlag()
                result.success(null)
            }
            "deleteKey" -> { keyStore().deleteEntry(alias(call)); result.success(null) }
            "cancelAuthentication" -> { cancelPrompt(); credentials?.locked(); result.success(null) }
            "wrap", "unwrap" -> crypt(call, result)
            else -> result.notImplemented()
        }
    }

    private fun crypt(call: MethodCall, result: MethodChannel.Result) {
        if (pending != null) { result.error("busy", getString(R.string.biometric_active), null); return }
        val alias = alias(call)
        val biometric = call.argument<Boolean>("biometric") == true
        require(biometric == alias.substringAfterLast('.').startsWith("biometric-"))
        if (biometric && !available()) { result.error("unavailable", getString(R.string.biometric_unavailable), null); return }
        val encrypt = call.method == "wrap"
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        val bytes: ByteArray
        if (encrypt) {
            bytes = call.argument<ByteArray>("data")?.copyOf() ?: throw IllegalArgumentException()
            try {
                require(bytes.size in 1..8192)
                cipher.init(Cipher.ENCRYPT_MODE, key(alias, true, biometric))
            }
            catch (error: Exception) { bytes.fill(0); throw error }
        } else {
            val envelope = call.argument<Map<String, String>>("envelope") ?: throw IllegalArgumentException()
            val iv = Base64.decode(envelope.getValue("iv"), Base64.NO_WRAP)
            bytes = Base64.decode(envelope.getValue("ciphertext"), Base64.NO_WRAP)
            require(iv.size == 12 && bytes.size in 16..16384)
            cipher.init(Cipher.DECRYPT_MODE, key(alias, false, biometric), GCMParameterSpec(128, iv))
        }
        if (!biometric) {
            try { deliver(result, finish(cipher, bytes, encrypt, alias)) }
            finally { bytes.fill(0) }
            return
        }
        pending = result
        pendingBytes = bytes
        try {
            prompt = BiometricPrompt(this, ContextCompat.getMainExecutor(this),
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(auth: BiometricPrompt.AuthenticationResult) {
                        // A cancelled prompt may complete after a new request has started.
                        if (pending !== result) return
                        val reply = result
                        pending = null
                        try {
                            val authorized = auth.cryptoObject?.cipher ?: throw IllegalStateException()
                            deliver(reply, finish(authorized, bytes, encrypt, alias))
                        } catch (error: Exception) {
                            securityError(reply, error, true)
                        } finally { bytes.fill(0); pendingBytes = null; prompt = null }
                    }
                    override fun onAuthenticationError(code: Int, message: CharSequence) {
                        if (pending !== result) return
                        val reply = result
                        pending = null
                        bytes.fill(0); pendingBytes = null; prompt = null
                        val cancelled = code == BiometricPrompt.ERROR_USER_CANCELED ||
                            code == BiometricPrompt.ERROR_CANCELED || code == BiometricPrompt.ERROR_NEGATIVE_BUTTON
                        reply.error(if (cancelled) "cancelled" else "unavailable", getString(R.string.biometric_ended), null)
                    }
                })
            val info = BiometricPrompt.PromptInfo.Builder()
                .setTitle(if (encrypt) getString(R.string.biometric_enable) else getString(R.string.biometric_unlock))
                .setSubtitle(getString(R.string.biometric_subtitle))
                .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
                .setNegativeButtonText(getString(R.string.biometric_use_password))
                .setConfirmationRequired(true)
                .build()
            prompt!!.authenticate(info, BiometricPrompt.CryptoObject(cipher))
        }
        catch (error: Exception) {
            pending = null
            pendingBytes?.fill(0); pendingBytes = null; prompt = null
            securityError(result, error, true)
        }
    }

    private fun finish(cipher: Cipher, bytes: ByteArray, encrypt: Boolean, alias: String): Any {
        // updateAAD itself calls Keystore. Auth-per-use keys must be authorized
        // by BiometricPrompt BEFORE updateAAD, not just before doFinal.
        // Keep the exact v1 AAD/envelope so existing wrappers remain readable.
        cipher.updateAAD(alias.toByteArray(Charsets.UTF_8))
        val output = cipher.doFinal(bytes)
        if (!encrypt) return output
        return try {
            mapOf("iv" to Base64.encodeToString(cipher.iv, Base64.NO_WRAP),
                "ciphertext" to Base64.encodeToString(output, Base64.NO_WRAP))
        } finally { output.fill(0) }
    }

    private fun deliver(result: MethodChannel.Result, value: Any) {
        try { result.success(value) }
        finally { if (value is ByteArray) value.fill(0) }
    }

    private fun cancelPrompt() {
        val reply = pending
        pending = null
        prompt?.cancelAuthentication()
        prompt = null
        pendingBytes?.fill(0)
        pendingBytes = null
        reply?.error("cancelled", getString(R.string.biometric_cancelled), null)
    }

    private fun updateScreenFlag() {
        if (protectScreen) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
    override fun onPause() {
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        super.onPause()
    }
    override fun onStop() {
        cancelPrompt()
        super.onStop()
    }
    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent); setIntent(intent)
        if (integration != null) { initialIntentReceived = true; integration?.receive(intent) }
        else initialIntentReceived = false
    }
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        integration?.onActivityResult(requestCode, resultCode, data)
    }
    override fun onResume() {
        super.onResume()
        if (vaultActivities.any { it is CredentialActivity }) credentialLease = acquireCredentialVault(this)
        updateScreenFlag(); integration?.resume()
    }
    override fun onDestroy() {
        channel?.invokeMethod("lock", null)
        vaultActivities.remove(this); cancelPrompt(); credentials?.destroy(); integration?.destroy(); super.onDestroy()
    }
}
