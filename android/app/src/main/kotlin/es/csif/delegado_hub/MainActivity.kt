package es.csif.delegado_hub

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID

class MainActivity : FlutterActivity() {
    private class Share(val uri: Uri?, val text: String?)

    private val channelName = "es.csif.delegado_hub/share"
    private var channel: MethodChannel? = null
    private val queue = mutableListOf<Share>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "getShared" -> takeShared(result)
                "clear" -> {
                    sharedDir().deleteRecursively()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        collect(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (collect(intent)) channel?.invokeMethod("newShare", null)
    }

    private fun sharedDir() = File(cacheDir, "shared")

    @Suppress("DEPRECATION")
    private fun streamOf(i: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= 33) i.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        else i.getParcelableExtra(Intent.EXTRA_STREAM)

    @Suppress("DEPRECATION")
    private fun streamsOf(i: Intent): List<Uri>? =
        if (Build.VERSION.SDK_INT >= 33) i.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
        else i.getParcelableArrayListExtra(Intent.EXTRA_STREAM)

    private fun collect(i: Intent?): Boolean {
        if (i == null) return false
        val text = i.getStringExtra(Intent.EXTRA_TEXT)
        val added = when (i.action) {
            Intent.ACTION_SEND -> {
                val uri = streamOf(i)
                if (uri == null && text.isNullOrBlank()) {
                    false
                } else {
                    queue.add(Share(uri, text))
                    true
                }
            }
            Intent.ACTION_SEND_MULTIPLE -> {
                val uris = streamsOf(i) ?: emptyList()
                uris.forEachIndexed { n, u -> queue.add(Share(u, if (n == 0) text else null)) }
                uris.isNotEmpty()
            }
            else -> false
        }
        if (added) setIntent(Intent(Intent.ACTION_MAIN))
        return added
    }

    private fun takeShared(result: MethodChannel.Result) {
        val jobs = queue.toList()
        queue.clear()
        Thread {
            val out = ArrayList<Map<String, Any?>>()
            for (s in jobs) {
                try {
                    out.add(toMap(s))
                } catch (e: Exception) {
                    out.add(mapOf("error" to (e.message ?: "No se pudo leer el archivo")))
                }
            }
            runOnUiThread { result.success(out) }
        }.start()
    }

    private fun displayName(uri: Uri): String? =
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            if (c.moveToFirst()) c.getString(0) else null
        }

    private fun toMap(s: Share): Map<String, Any?> {
        val uri = s.uri ?: return mapOf("text" to s.text)
        val name = displayName(uri) ?: "archivo"
        val dir = sharedDir().apply { mkdirs() }
        val safe = name.replace(Regex("[^A-Za-z0-9._-]"), "_")
        val file = File(dir, UUID.randomUUID().toString() + "_" + safe)
        val input = contentResolver.openInputStream(uri) ?: throw Exception("No se pudo abrir $name")
        input.use { src -> file.outputStream().use { dst -> src.copyTo(dst) } }
        return mapOf(
            "name" to name,
            "mime" to (contentResolver.getType(uri) ?: ""),
            "path" to file.absolutePath,
            "size" to file.length(),
            "text" to s.text
        )
    }
}