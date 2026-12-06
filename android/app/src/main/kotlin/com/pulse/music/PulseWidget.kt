package com.pulse.music

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel

/** Home-screen player: title, artist, previous / play-pause / next. */
class PulseWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context)

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action?.removePrefix(PREFIX) ?: return
        if (action in setOf("prev", "toggle", "next")) send(context.applicationContext, action)
    }

    companion object {
        const val PREFS = "pulse_widget"
        const val LIME = 0xFFC6F432.toInt()
        private const val PREFIX = "com.pulse.music.widget."

        /** Hands the button to Dart. If the app isn't running, this starts it in the background first;
         *  Flutter buffers the message until Dart has restored the queue and set its handler. */
        // shortcut: no goAsync, so the system could kill a cold-started process before playback begins; add a wake/foreground step if that shows up.
        private fun send(context: Context, action: String) {
            val engine = FlutterEngineCache.getInstance().get(AudioServicePlugin.getFlutterEngineId())
                ?: AudioServicePlugin.getFlutterEngine(context).also { registerChannels(it, context) }
            MethodChannel(engine.dartExecutor.binaryMessenger, "pulse/widget").invokeMethod(action, null)
        }

        fun render(context: Context) {
            val p = context.getSharedPreferences(PREFS, 0)
            val v = RemoteViews(context.packageName, R.layout.widget)
            v.setTextViewText(R.id.title, p.getString("title", null) ?: "Pulse")
            v.setTextViewText(R.id.artist, p.getString("artist", null) ?: "Tap play to start")
            v.setImageViewResource(R.id.play_icon, if (p.getBoolean("playing", false)) R.drawable.ic_w_pause else R.drawable.ic_w_play)
            v.setInt(R.id.play_bg, "setColorFilter", p.getInt("accent", LIME))
            v.setOnClickPendingIntent(R.id.prev, button(context, "prev"))
            v.setOnClickPendingIntent(R.id.play, button(context, "toggle"))
            v.setOnClickPendingIntent(R.id.next, button(context, "next"))
            v.setOnClickPendingIntent(
                R.id.info,
                PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE),
            )
            AppWidgetManager.getInstance(context).updateAppWidget(ComponentName(context, PulseWidget::class.java), v)
        }

        private fun button(context: Context, action: String) = PendingIntent.getBroadcast(
            context, action.hashCode(),
            Intent(context, PulseWidget::class.java).setAction(PREFIX + action),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }
}
