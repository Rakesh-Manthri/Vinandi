package io.github.rakeshmanthri.vinandi

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.KeyEvent
import android.widget.RemoteViews
import com.ryanheise.audioservice.MediaButtonReceiver

class PlayerWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context)
    }

    companion object {
        private var label = "Vinandi"
        private var active = false

        fun refresh(context: Context, title: String, artist: String, playing: Boolean) {
            label = listOf(title, artist).filter { it.isNotEmpty() }.joinToString("\n")
            active = playing
            render(context)
        }

        private fun render(context: Context) {
            val views = RemoteViews(context.packageName, R.layout.player_widget)
            views.setTextViewText(R.id.title, label)
            views.setImageViewResource(R.id.toggle, if (active) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play)
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val launch = Intent(context, MainActivity::class.java)
            views.setOnClickPendingIntent(R.id.title, PendingIntent.getActivity(context, 0, launch, flags))
            for ((view, key) in mapOf(R.id.toggle to KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
                R.id.next to KeyEvent.KEYCODE_MEDIA_NEXT, R.id.previous to KeyEvent.KEYCODE_MEDIA_PREVIOUS)) {
                val intent = Intent(context, MediaButtonReceiver::class.java)
                    .setAction(Intent.ACTION_MEDIA_BUTTON)
                    .putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, key))
                views.setOnClickPendingIntent(view, PendingIntent.getBroadcast(context, key, intent, flags))
            }
            AppWidgetManager.getInstance(context).updateAppWidget(ComponentName(context, PlayerWidget::class.java), views)
        }
    }
}
