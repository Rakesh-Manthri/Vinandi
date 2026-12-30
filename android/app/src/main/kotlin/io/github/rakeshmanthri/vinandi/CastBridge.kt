package io.github.rakeshmanthri.vinandi

import android.content.Context
import androidx.mediarouter.media.MediaRouteSelector
import androidx.mediarouter.media.MediaRouter
import com.google.android.gms.cast.CastMediaControlIntent
import com.google.android.gms.cast.MediaInfo
import com.google.android.gms.cast.MediaLoadRequestData
import com.google.android.gms.cast.MediaMetadata
import com.google.android.gms.cast.framework.CastContext
import com.google.android.gms.cast.framework.CastOptions
import com.google.android.gms.cast.framework.OptionsProvider
import com.google.android.gms.cast.framework.SessionProvider
import io.flutter.plugin.common.MethodChannel

class ReceiverOptions : OptionsProvider {
    override fun getCastOptions(context: Context): CastOptions = CastOptions.Builder()
        .setReceiverApplicationId(CastMediaControlIntent.DEFAULT_MEDIA_RECEIVER_APPLICATION_ID)
        .build()

    override fun getAdditionalSessionProviders(context: Context): List<SessionProvider>? = null
}

class CastBridge(private val context: Context) {
    private val selector = MediaRouteSelector.Builder()
        .addControlCategory(CastMediaControlIntent.categoryForCast(CastMediaControlIntent.DEFAULT_MEDIA_RECEIVER_APPLICATION_ID))
        .build()
    private val router by lazy { MediaRouter.getInstance(context) }
    private val callback = object : MediaRouter.Callback() {}

    @Suppress("DEPRECATION")
    fun handle(channel: MethodChannel) {
        channel.setMethodCallHandler { call, result ->
            try {
                val manager = CastContext.getSharedInstance(context).sessionManager
                val client = manager.currentCastSession?.remoteMediaClient
                when (call.method) {
                    "scan" -> {
                        router.addCallback(selector, callback, MediaRouter.CALLBACK_FLAG_REQUEST_DISCOVERY)
                        result.success(null)
                    }
                    "stopScan" -> {
                        router.removeCallback(callback)
                        result.success(null)
                    }
                    "devices" -> result.success(router.routes.filter { it.matchesSelector(selector) }
                        .associate { it.id to it.name })
                    "connect" -> {
                        router.routes.first { it.id == call.argument<String>("id") }.select()
                        result.success(null)
                    }
                    "status" -> result.success(client?.let {
                        mapOf("playing" to it.isPlaying, "buffering" to it.isBuffering,
                            "failed" to (it.mediaStatus?.idleReason == com.google.android.gms.cast.MediaStatus.IDLE_REASON_ERROR),
                            "position" to it.approximateStreamPosition, "finished" to
                            (it.mediaStatus?.idleReason == com.google.android.gms.cast.MediaStatus.IDLE_REASON_FINISHED))
                    })
                    "load" -> {
                        val metadata = MediaMetadata(MediaMetadata.MEDIA_TYPE_MUSIC_TRACK)
                        metadata.putString(MediaMetadata.KEY_TITLE, call.argument<String>("title")!!)
                        metadata.putString(MediaMetadata.KEY_ARTIST, call.argument<String>("artist")!!)
                        val media = MediaInfo.Builder(call.argument<String>("url")!!)
                            .setStreamType(MediaInfo.STREAM_TYPE_BUFFERED)
                            .setContentType(call.argument<String>("type")!!)
                            .setMetadata(metadata).build()
                        val request = MediaLoadRequestData.Builder().setMediaInfo(media)
                            .setCurrentTime(call.argument<Number>("position")!!.toLong()).setAutoplay(true).build()
                        requireNotNull(client).load(request).setResultCallback {
                            result.success(it.status.isSuccess)
                        }
                    }
                    "disconnect" -> {
                        manager.endCurrentSession(true)
                        result.success(null)
                    }
                    "play", "pause", "seek" -> {
                        val remote = requireNotNull(client)
                        when (call.method) {
                            "play" -> remote.play()
                            "pause" -> remote.pause()
                            else -> remote.seek(call.argument<Number>("position")!!.toLong())
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("cast", e.message, null)
            }
        }
    }
}
