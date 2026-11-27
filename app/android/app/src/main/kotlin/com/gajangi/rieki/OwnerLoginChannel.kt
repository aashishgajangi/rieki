package com.gajangi.rieki

import android.app.Activity
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseException
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.FirebaseUser
import com.google.firebase.auth.OAuthProvider
import com.google.firebase.auth.PhoneAuthCredential
import com.google.firebase.auth.PhoneAuthOptions
import com.google.firebase.auth.PhoneAuthProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.TimeUnit

/**
 * The owner's login for the cloud (docs/10-cloud.md, lib/sync/android_login.dart):
 * Firebase mobile OTP or Google. Firebase is started only here, when the
 * owner turns the cloud on or restores a book — never at app start — and
 * the login is signed out again once its token is handed over.
 */
class OwnerLoginChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private var verificationId: String? = null
    private var resendToken: PhoneAuthProvider.ForceResendingToken? = null
    private var autoUser: FirebaseUser? = null

    init {
        MethodChannel(messenger, "rieki/owner_login").setMethodCallHandler { call, result ->
            when (call.method) {
                "available" -> result.success(configured())
                "sendCode" -> sendCode(call.argument<String>("phone") ?: "", call.argument<Boolean>("resend") == true, result)
                "verify" -> verify(call.argument<String>("code") ?: "", result)
                "google" -> google(result)
                "signOut" -> {
                    if (configured()) auth()?.signOut()
                    verificationId = null
                    autoUser = null
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** This build has the Firebase settings (from ~/AndroidKeys at build time). */
    private fun configured(): Boolean =
        activity.resources.getIdentifier("google_app_id", "string", activity.packageName) != 0

    private fun auth(): FirebaseAuth? {
        if (!configured()) return null
        val app = FirebaseApp.getApps(activity).firstOrNull() ?: FirebaseApp.initializeApp(activity) ?: return null
        return FirebaseAuth.getInstance(app)
    }

    private fun token(user: FirebaseUser?, result: MethodChannel.Result) {
        if (user == null) {
            result.error("login", "Sign-in did not finish. Try again.", null)
            return
        }
        user.getIdToken(true)
            .addOnSuccessListener { result.success(it.token) }
            .addOnFailureListener { result.error("login", it.message, null) }
    }

    /** Sends the OTP. Answers null when the code was sent, or a token when
     *  Android confirmed the number on its own. */
    private fun sendCode(phone: String, resend: Boolean, result: MethodChannel.Result) {
        val a = auth() ?: return result.error("login", "Cloud login is not set up in this version of Rieki.", null)
        autoUser = null
        var answered = false
        val callbacks = object : PhoneAuthProvider.OnVerificationStateChangedCallbacks() {
            override fun onVerificationCompleted(credential: PhoneAuthCredential) {
                a.signInWithCredential(credential).addOnCompleteListener { t ->
                    if (!answered) {
                        answered = true
                        if (t.isSuccessful) token(t.result?.user, result) else result.error("login", t.exception?.message, null)
                    } else if (t.isSuccessful) {
                        autoUser = t.result?.user // the code arrived and was read: no typing needed
                    }
                }
            }

            override fun onVerificationFailed(e: FirebaseException) {
                if (!answered) {
                    answered = true
                    result.error("login", e.message, null)
                }
            }

            override fun onCodeSent(id: String, token: PhoneAuthProvider.ForceResendingToken) {
                verificationId = id
                resendToken = token
                if (!answered) {
                    answered = true
                    result.success(null)
                }
            }
        }
        val options = PhoneAuthOptions.newBuilder(a)
            .setPhoneNumber(phone)
            .setTimeout(60L, TimeUnit.SECONDS)
            .setActivity(activity)
            .setCallbacks(callbacks)
        val again = resendToken
        if (resend && again != null) options.setForceResendingToken(again)
        PhoneAuthProvider.verifyPhoneNumber(options.build())
    }

    private fun verify(code: String, result: MethodChannel.Result) {
        val a = auth() ?: return result.error("login", "Cloud login is not set up in this version of Rieki.", null)
        autoUser?.let { return token(it, result) }
        val id = verificationId ?: return result.error("login", "Ask for a new code.", null)
        a.signInWithCredential(PhoneAuthProvider.getCredential(id, code.trim()))
            .addOnSuccessListener { token(it.user, result) }
            .addOnFailureListener { result.error("login", "That code is not right, or it has expired.", null) }
    }

    private fun google(result: MethodChannel.Result) {
        val a = auth() ?: return result.error("login", "Cloud login is not set up in this version of Rieki.", null)
        val pending = a.pendingAuthResult
        (pending ?: a.startActivityForSignInWithProvider(activity, OAuthProvider.newBuilder("google.com").build()))
            .addOnSuccessListener { token(it.user, result) }
            .addOnFailureListener {
                val m = it.message ?: ""
                if (m.contains("cancel", ignoreCase = true)) result.success("") else result.error("login", m, null)
            }
    }
}
