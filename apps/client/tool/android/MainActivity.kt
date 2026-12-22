package com.hackmate.app.hackmate

import android.os.Bundle
import androidx.credentials.ClearCredentialStateRequest
import androidx.credentials.Credential
import androidx.credentials.CredentialManager
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import androidx.credentials.exceptions.NoCredentialException
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class MainActivity : FlutterActivity() {
    private val channelName = "com.hackmate.app/google_auth"
    private lateinit var credentialManager: CredentialManager

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        credentialManager = CredentialManager.create(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "signIn" -> {
                        val serverClientId = call.argument<String>("serverClientId")
                        if (serverClientId.isNullOrBlank()) {
                            result.error(
                                "missing_client_id",
                                "GOOGLE_WEB_CLIENT_ID is not configured.",
                                null,
                            )
                            return@setMethodCallHandler
                        }
                        handleCredentialSignIn(serverClientId, result)
                    }
                    "signOut" -> {
                        CoroutineScope(Dispatchers.Main).launch {
                            try {
                                credentialManager.clearCredentialState(
                                    ClearCredentialStateRequest(),
                                )
                            } catch (_: Exception) {
                            }
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun handleCredentialSignIn(
        serverClientId: String,
        result: MethodChannel.Result,
    ) {
        CoroutineScope(Dispatchers.Main).launch {
            try {
                val googleIdOption = GetGoogleIdOption.Builder()
                    .setFilterByAuthorizedAccounts(false)
                    .setServerClientId(serverClientId)
                    .setAutoSelectEnabled(false)
                    .build()

                val request = GetCredentialRequest.Builder()
                    .addCredentialOption(googleIdOption)
                    .build()

                val response = credentialManager.getCredential(
                    context = this@MainActivity,
                    request = request,
                )
                extractIdToken(response.credential, result)
            } catch (_: GetCredentialCancellationException) {
                result.error("canceled", "Sign-in canceled", null)
            } catch (_: NoCredentialException) {
                try {
                    val signInWithGoogle =
                        GetSignInWithGoogleOption.Builder(serverClientId).build()
                    val fallbackRequest = GetCredentialRequest.Builder()
                        .addCredentialOption(signInWithGoogle)
                        .build()
                    val response = credentialManager.getCredential(
                        context = this@MainActivity,
                        request = fallbackRequest,
                    )
                    extractIdToken(response.credential, result)
                } catch (_: GetCredentialCancellationException) {
                    result.error("canceled", "Sign-in canceled", null)
                } catch (ex: GetCredentialException) {
                    result.error(
                        "credential_error",
                        ex.message ?: "Credential Manager failed",
                        null,
                    )
                }
            } catch (e: GetCredentialException) {
                result.error(
                    "credential_error",
                    e.message ?: "Credential Manager failed",
                    null,
                )
            } catch (e: Exception) {
                result.error(
                    "unknown_error",
                    e.message ?: "Unknown Google sign-in error",
                    null,
                )
            }
        }
    }

    private fun extractIdToken(
        credential: Credential,
        result: MethodChannel.Result,
    ) {
        if (credential is CustomCredential &&
            credential.type == GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL
        ) {
            val googleCred = GoogleIdTokenCredential.createFrom(credential.data)
            result.success(googleCred.idToken)
        } else {
            result.error(
                "unexpected_credential",
                "Unexpected credential type: ${credential.type}",
                null,
            )
        }
    }
}
