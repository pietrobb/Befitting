package io.github.pietrobb.befitting

import android.content.Context
import android.content.Intent
import com.journeyapps.barcodescanner.ScanContract
import com.journeyapps.barcodescanner.ScanOptions

/** Čítačka ZXing, celá z otvoreného kódu. */
object Scanner {
    fun intent(context: Context): Intent? {
        val options = ScanOptions()
            .setDesiredBarcodeFormats(ScanOptions.EAN_13, ScanOptions.EAN_8, ScanOptions.UPC_A)
            .setPrompt("Namierte na čiarový kód.\nSvetlo zapnete tlačidlom hlasitosti hore.")
            .setBeepEnabled(false)
            .setOrientationLocked(false)
        return ScanContract().createIntent(context, options)
    }

    fun code(resultCode: Int, data: Intent?): String? = ScanContract().parseResult(resultCode, data).contents
}
