package com.pulse.music

import android.content.ContentUris
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Native channels Dart needs. Registered on every engine, including one started by the widget with no activity. */
fun registerChannels(engine: FlutterEngine, context: Context) {
    val main = Handler(Looper.getMainLooper())
    MethodChannel(engine.dartExecutor.binaryMessenger, "pulse/media").setMethodCallHandler { call, result ->
        if (call.method == "songs") {
            Thread {
                try {
                    val songs = querySongs(context)
                    main.post { result.success(songs) }
                } catch (e: Exception) {
                    main.post { result.error("query", e.message, null) }
                }
            }.start()
        } else result.notImplemented()
    }
    MethodChannel(engine.dartExecutor.binaryMessenger, "pulse/widget").setMethodCallHandler { call, result ->
        if (call.method == "update") {
            context.getSharedPreferences(PulseWidget.PREFS, 0).edit()
                .putString("title", call.argument<String>("title"))
                .putString("artist", call.argument<String>("artist"))
                .putBoolean("playing", call.argument<Boolean>("playing") == true)
                .putInt("accent", call.argument<Number>("accent")?.toInt() ?: PulseWidget.LIME)
                .apply()
            PulseWidget.render(context)
            result.success(null)
        } else result.notImplemented()
    }
}

private fun querySongs(context: Context): List<Map<String, Any?>> {
    val cols = mutableListOf(
        MediaStore.Audio.Media._ID, MediaStore.Audio.Media.TITLE, MediaStore.Audio.Media.ARTIST,
        MediaStore.Audio.Media.ALBUM, MediaStore.Audio.Media.ALBUM_ID, MediaStore.Audio.Media.DURATION,
        MediaStore.Audio.Media.DATA, MediaStore.Audio.Media.DATE_ADDED, MediaStore.Audio.Media.YEAR,
        MediaStore.Audio.Media.TRACK,
    )
    if (Build.VERSION.SDK_INT >= 30) cols.add(MediaStore.Audio.Media.GENRE)
    val out = mutableListOf<Map<String, Any?>>()
    val uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
    context.contentResolver.query(uri, cols.toTypedArray(), "${MediaStore.Audio.Media.DURATION} > 0", null, null)?.use { c ->
        while (c.moveToNext()) {
            val id = c.getLong(0)
            out.add(mapOf(
                "id" to id,
                "uri" to ContentUris.withAppendedId(uri, id).toString(),
                "title" to c.getString(1),
                "artist" to c.getString(2),
                "album" to c.getString(3),
                "albumId" to c.getLong(4),
                "duration" to c.getLong(5),
                "path" to c.getString(6),
                "added" to c.getLong(7),
                "year" to c.getInt(8),
                "track" to c.getInt(9),
                "genre" to if (cols.size > 10) c.getString(10) else null,
            ))
        }
    }
    return out
}
