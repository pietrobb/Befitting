package io.github.pietrobb.befitting.tracking

import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import com.google.android.gms.location.ActivityRecognition
import com.google.android.gms.location.ActivityTransition
import com.google.android.gms.location.ActivityTransitionRequest
import com.google.android.gms.location.ActivityTransitionResult
import com.google.android.gms.location.DetectedActivity

/** Služby Google Play hlásia začiatok chôdze a jazdy. Hlásenie môže meškať aj neprísť, kroky preto počíta aj TrackingService. */
object WalkDetector {
    var error: String? = null
        private set

    private val onFoot = listOf(DetectedActivity.WALKING, DetectedActivity.RUNNING)
    private val riding = listOf(DetectedActivity.IN_VEHICLE, DetectedActivity.ON_BICYCLE)

    @SuppressLint("MissingPermission") // Volá sa až po kontrole v Tracking.arm().
    fun start(context: Context) {
        val app = context.applicationContext
        val transitions = (onFoot + riding).map {
            ActivityTransition.Builder()
                .setActivityType(it)
                .setActivityTransition(ActivityTransition.ACTIVITY_TRANSITION_ENTER)
                .build()
        }
        ActivityRecognition.getClient(app)
            .requestActivityTransitionUpdates(ActivityTransitionRequest(transitions), pendingIntent(app))
            .addOnSuccessListener { error = null; Diag.log(app, "transitions", "registered") }
            .addOnFailureListener { error = it.toString(); Diag.log(app, "transitions_error", it.toString()) }
    }

    @SuppressLint("MissingPermission")
    fun stop(context: Context) {
        ActivityRecognition.getClient(context).removeActivityTransitionUpdates(pendingIntent(context))
    }

    /** Musí byť meniteľný, výsledok doň vkladajú služby Google Play. Cieľ je pevne náš prijímač. */
    private fun pendingIntent(context: Context): PendingIntent {
        val mutable = if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
        return PendingIntent.getBroadcast(
            context, 3, Intent(context, TransitionReceiver::class.java), PendingIntent.FLAG_UPDATE_CURRENT or mutable,
        )
    }

    fun actionFor(type: Int): String? = when (type) {
        in onFoot -> TrackingService.ACTION_WALKING
        in riding -> TrackingService.ACTION_VEHICLE
        else -> null
    }
}

class TransitionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val last = ActivityTransitionResult.extractResult(intent)?.transitionEvents?.lastOrNull() ?: return
        Diag.log(context, "transition", "type=${last.activityType}")
        val action = WalkDetector.actionFor(last.activityType) ?: return
        // Jazda nás zaujíma len vtedy, keď už niečo beží.
        if (action == TrackingService.ACTION_VEHICLE && TrackingService.instance == null) return
        Tracking.start(context, action)
    }
}
