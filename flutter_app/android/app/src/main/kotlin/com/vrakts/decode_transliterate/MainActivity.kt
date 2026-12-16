package com.vrakts.decode_transliterate

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Receives text from other apps and hands it to Flutter:
 *
 * - "Share" (ACTION_SEND, text/plain): the text is put in the input field.
 * - Text selection menu → "Transliterate" (ACTION_PROCESS_TEXT): the text is
 *   put in the input field and, when the other app allows editing, the
 *   result can be sent back to replace the selected text.
 */
class MainActivity : FlutterActivity() {

    private var channel: MethodChannel? = null
    private var pending: Map<String, Any>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        pending = incomingText(intent)

        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "takeIncomingText" -> {
                        result.success(pending)
                        pending = null
                    }
                    "replaceText" -> {
                        val text = call.argument<String>("text") ?: ""
                        setResult(
                            Activity.RESULT_OK,
                            Intent().putExtra(Intent.EXTRA_PROCESS_TEXT, text),
                        )
                        result.success(null)
                        finish()
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)

        val incoming = incomingText(intent) ?: return
        val current = channel
        if (current != null) {
            current.invokeMethod("incomingText", incoming)
        } else {
            pending = incoming
        }
    }

    private fun incomingText(intent: Intent?): Map<String, Any>? {
        if (intent == null) return null

        return when (intent.action) {
            Intent.ACTION_SEND -> {
                val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
                    ?: return null
                mapOf("text" to text, "canReplace" to false)
            }
            Intent.ACTION_PROCESS_TEXT -> {
                val text = intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)?.toString()
                    ?: return null
                val readOnly = intent.getBooleanExtra(Intent.EXTRA_PROCESS_TEXT_READONLY, false)
                // A result only reaches the other app if it asked for one.
                mapOf("text" to text, "canReplace" to (!readOnly && callingActivity != null))
            }
            else -> null
        }
    }

    companion object {
        private const val CHANNEL = "decode_transliterate/incoming_text"
    }
}
