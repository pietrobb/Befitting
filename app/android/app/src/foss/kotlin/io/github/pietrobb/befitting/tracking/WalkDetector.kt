package io.github.pietrobb.befitting.tracking

import android.content.Context

/** Bez služieb Googlu: na kroky čaká samotná TrackingService. */
object WalkDetector {
    const val NEEDS_SERVICE = true
    val error: String? = null

    fun start(context: Context) = Unit
    fun stop(context: Context) = Unit
}
