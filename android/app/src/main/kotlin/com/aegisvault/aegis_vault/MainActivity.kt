package com.aegisvault.aegis_vault

import android.content.ClipData
import android.content.ClipboardManager
import android.os.Build
import android.os.PersistableBundle
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.view.WindowManager
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterFragmentActivity() {
    private val authenticators = BiometricManager.Authenticators.BIOMETRIC_STRONG or
        (if (Build.VERSION.SDK_INT >= 30) BiometricManager.Authenticators.DEVICE_CREDENTIAL else 0)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aegis/device")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "available" -> result.success(BiometricManager.from(this)
                            .canAuthenticate(authenticators) == BiometricManager.BIOMETRIC_SUCCESS)
                        "copy" -> {
                            val clip = ClipData.newPlainText("Aegis", call.arguments as String)
                            if (Build.VERSION.SDK_INT >= 24) {
                                clip.description.extras = PersistableBundle().apply {
                                    putBoolean("android.content.extra.IS_SENSITIVE", true)
                                }
                            }
                            getSystemService(ClipboardManager::class.java).setPrimaryClip(clip)
                            result.success(null)
                        }
                        "seal", "open", "remove" -> protect(call, result)
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) {
                    result.error("unavailable", "Device protection unavailable", null)
                }
            }
    }

    private fun protect(call: MethodCall, reply: MethodChannel.Result) {
        val slot = requireNotNull(call.argument<String>("slot"))
        require(slot.matches(Regex("[a-f0-9]{32}")))
        val alias = "aegis.v2.$slot"
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        if (call.method == "remove") {
            store.deleteEntry(alias)
            reply.success(null)
            return
        }

        val input = requireNotNull(call.argument<ByteArray>("data"))
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        val sealing = call.method == "seal"
        if (sealing) {
            require(input.size == 32 && !store.containsAlias(alias))
            val spec = KeyGenParameterSpec.Builder(alias,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setKeySize(256)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setUserAuthenticationRequired(true)
            if (Build.VERSION.SDK_INT >= 30) {
                spec.setUserAuthenticationParameters(0,
                    KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL)
            }
            val generator = KeyGenerator.getInstance("AES", "AndroidKeyStore")
            generator.init(spec.build())
            cipher.init(Cipher.ENCRYPT_MODE, generator.generateKey())
        } else {
            require(input.size == 60)
            cipher.init(Cipher.DECRYPT_MODE, store.getKey(alias, null),
                GCMParameterSpec(128, input, 0, 12))
        }
        val info = BiometricPrompt.PromptInfo.Builder()
            .setTitle(if (sealing) "Protect Aegis Vault" else "Verify Aegis Vault access")
            .setAllowedAuthenticators(authenticators)
        if (Build.VERSION.SDK_INT < 30) info.setNegativeButtonText("Cancel")
        val prompt = BiometricPrompt(this, ContextCompat.getMainExecutor(this),
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationError(code: Int, message: CharSequence) {
                    input.fill(0)
                    reply.error("cancelled", "Device verification stopped", null)
                }

                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                    try {
                        val op = requireNotNull(result.cryptoObject?.cipher)
                        val bytes = if (sealing) op.iv + op.doFinal(input)
                            else op.doFinal(input, 12, input.size - 12)
                        try {
                            reply.success(bytes)
                        } finally {
                            // MethodChannel has serialized the result into its own buffer.
                            bytes.fill(0)
                        }
                    } catch (_: Exception) {
                        reply.error("failed", "Key unavailable", null)
                    } finally {
                        input.fill(0)
                    }
                }
            })
        prompt.authenticate(info.build(), BiometricPrompt.CryptoObject(cipher))
    }
}
