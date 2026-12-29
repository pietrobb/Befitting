package io.github.pietrobb.befitting

import android.app.Activity
import android.app.AlertDialog
import android.os.Bundle

/** Čo appka robí s údajmi z Health Connect. Otvára ju odkaz na zásady súkromia v otázke na povolenie. */
class HealthPrivacyActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Light_Dialog_Alert)
            .setTitle(R.string.app_name)
            .setMessage(text(R.string.health_privacy))
            .setPositiveButton(android.R.string.ok, null)
            .setOnDismissListener { finish() }
            .show()
    }
}
