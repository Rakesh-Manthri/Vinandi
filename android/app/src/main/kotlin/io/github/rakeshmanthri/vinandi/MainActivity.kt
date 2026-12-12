package io.github.rakeshmanthri.vinandi

import android.content.ContentUris
import android.os.Build
import android.provider.MediaStore.Audio.Media
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        CastBridge(applicationContext).handle(MethodChannel(engine.dartExecutor.binaryMessenger, "vinandi/cast"))
        MethodChannel(engine.dartExecutor.binaryMessenger, "vinandi/library").setMethodCallHandler { call, result ->
            when (call.method) {
                "widget" -> {
                    PlayerWidget.refresh(applicationContext, call.argument<String>("title") ?: "Vinandi",
                        call.argument<String>("artist") ?: "", call.argument<Boolean>("playing") == true)
                    result.success(null)
                }
                "sdk" -> result.success(Build.VERSION.SDK_INT)
                "songs" -> Thread {
                    try {
                        val songs = scan()
                        runOnUiThread { result.success(songs) }
                    } catch (e: Exception) {
                        runOnUiThread { result.error("scan", e.message, null) }
                    }
                }.start()
                else -> result.notImplemented()
            }
        }
    }

    private fun scan(): List<Map<String, Any?>> {
        val uri = Media.EXTERNAL_CONTENT_URI
        val songs = mutableListOf<Map<String, Any?>>()
        val columns = mutableListOf(Media._ID, Media.TITLE, Media.ARTIST, Media.ALBUM, Media.DURATION, Media.YEAR,
            if (Build.VERSION.SDK_INT >= 29) Media.RELATIVE_PATH else Media.DATA)
        if (Build.VERSION.SDK_INT >= 30) columns.add(Media.GENRE)
        contentResolver.query(uri, columns.toTypedArray(), Media.IS_MUSIC + " != 0", null, Media.TITLE)?.use { c ->
            while (c.moveToNext()) {
                val url = ContentUris.withAppendedId(uri, c.getLong(0)).toString()
                val folder = c.getString(6)?.trimEnd('/')
                songs.add(mapOf("id" to url, "url" to url, "title" to c.getString(1),
                    "artist" to c.getString(2), "album" to c.getString(3), "durationMs" to c.getLong(4),
                    "year" to c.getInt(5), "genre" to if (c.columnCount > 7) c.getString(7) else null,
                    "folder" to if (Build.VERSION.SDK_INT >= 29) folder else folder?.substringBeforeLast('/')))
            }
        }
        return songs
    }
}
