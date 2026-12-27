package io.github.pietrobb.befitting.tracking

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Len ladiaca zostava. Emulátor nemá krokomer: adb shell am broadcast -n …/.tracking.DebugReceiver --ei steps 9 */
class DebugReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        TrackingService.instance?.debugSteps(intent.getIntExtra("steps", 0))
    }
}
