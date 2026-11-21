package com.yixia.yixia

import android.app.PendingIntent
import android.content.Intent
import android.net.Uri
import android.os.CancellationSignal
import android.os.OutcomeReceiver
import androidx.credentials.PasswordCredential
import androidx.credentials.PublicKeyCredential
import androidx.credentials.exceptions.*
import androidx.credentials.provider.*
import java.util.UUID

/** Query phase never opens the vault or exports a credential catalog while locked. */
class YixiaCredentialProviderService : CredentialProviderService() {
    override fun onBeginGetCredentialRequest(request: BeginGetCredentialRequest,
        cancellationSignal: CancellationSignal,
        callback: OutcomeReceiver<BeginGetCredentialResponse, GetCredentialException>) {
        if (cancellationSignal.isCanceled) return
        val session = CredentialSessions.Session("enumerate", begin = request)
        val response = BeginGetCredentialResponse.Builder().addAuthenticationAction(
            AuthenticationAction.Builder(getString(R.string.credential_unlock), launch(session)).build()
        ).build()
        callback.onResult(response)
    }
    override fun onBeginCreateCredentialRequest(request: BeginCreateCredentialRequest,
        cancellationSignal: CancellationSignal,
        callback: OutcomeReceiver<BeginCreateCredentialResponse, CreateCredentialException>) {
        if (cancellationSignal.isCanceled) return
        if (request.type != PasswordCredential.TYPE_PASSWORD_CREDENTIAL &&
            request.type != PublicKeyCredential.TYPE_PUBLIC_KEY_CREDENTIAL) {
            callback.onError(CreateCredentialUnsupportedException()); return
        }
        callback.onResult(BeginCreateCredentialResponse.Builder().addCreateEntry(
            CreateEntry.Builder(getString(R.string.app_name),
                launch(CredentialSessions.Session("create"))).build()).build())
    }
    override fun onClearCredentialStateRequest(request: ProviderClearCredentialStateRequest,
        cancellationSignal: CancellationSignal,
        callback: OutcomeReceiver<Void?, ClearCredentialException>) {
        // No signed-in account/session preference is retained by this provider.
        if (!cancellationSignal.isCanceled) callback.onResult(null)
    }
    private fun launch(session: CredentialSessions.Session) = CredentialSessions.launch(this, session)
}

internal object CredentialSessions {
    data class Session(val mode: String, val begin: BeginGetCredentialRequest? = null,
        val itemId: String? = null, val optionId: String? = null,
        val created: Long = android.os.SystemClock.elapsedRealtime())
    private val sessions = LinkedHashMap<String, Session>()
    @Synchronized fun launch(context: android.content.Context, session: Session): PendingIntent {
        expire()
        while (sessions.size >= 128) sessions.remove(sessions.keys.first())
        val id = UUID.randomUUID().toString(); sessions[id] = session
        val intent = Intent(context, CredentialActivity::class.java)
            .setData(Uri.parse("yixia-credential://request/$id"))
        return PendingIntent.getActivity(context, 0, intent,
            PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }
    @Synchronized fun take(intent: Intent): Session? {
        expire(); return sessions.remove(intent.data?.lastPathSegment)
    }
    private fun expire() {
        val now = android.os.SystemClock.elapsedRealtime()
        sessions.entries.removeAll { now - it.value.created > 300_000 }
    }
}

class CredentialActivity : MainActivity()
