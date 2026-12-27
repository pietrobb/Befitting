package dev.steenbakker.mobile_scanner

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Flutter registruje pluginy v oboch zostavách rovnako, foss však skutočný plugin s ML Kit neobsahuje. */
class MobileScannerPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit
}
