package com.example.nusantara_champions

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.MediaPlayer
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val channelName = "nusantara_champions/audio"
    private val sfxExecutor = Executors.newCachedThreadPool()
    private var bgmTrack: AudioTrack? = null
    private var bgmPlayer: MediaPlayer? = null
    @Volatile private var bgmPlaying = false
    private var bgmThread: Thread? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playSfx" -> {
                        val pcm = call.argument<ByteArray>("pcm")
                        val volume = (call.argument<Double>("volume") ?: 0.8).toFloat()
                        if (pcm != null && pcm.isNotEmpty()) {
                            playOneShot(pcm, volume)
                        }
                        result.success(null)
                    }
                    "playSfxFile" -> {
                        val path = call.argument<String>("path") ?: ""
                        val volume = (call.argument<Double>("volume") ?: 0.8).toFloat()
                        if (path.isNotEmpty()) {
                            playAudioFileOnce(path, volume)
                        }
                        result.success(null)
                    }
                    "startBgm" -> {
                        val pcm = call.argument<ByteArray>("pcm")
                        val volume = (call.argument<Double>("volume") ?: 0.4).toFloat()
                        if (pcm != null && pcm.isNotEmpty()) {
                            startBgmLoop(pcm, volume)
                        }
                        result.success(null)
                    }
                    "startBgmFile" -> {
                        val path = call.argument<String>("path") ?: ""
                        val volume = (call.argument<Double>("volume") ?: 0.4).toFloat()
                        if (path.isNotEmpty()) {
                            startBgmMediaPlayer(path, volume)
                        }
                        result.success(null)
                    }
                    "setBgmVolume" -> {
                        val volume = (call.argument<Double>("volume") ?: 0.4).toFloat().coerceIn(0f, 1f)
                        try {
                            bgmTrack?.setVolume(volume)
                        } catch (_: Exception) {}
                        try {
                            bgmPlayer?.setVolume(volume, volume)
                        } catch (_: Exception) {}
                        result.success(null)
                    }
                    "stopBgm" -> {
                        stopBgmAll()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun createTrack(sampleRate: Int, bufferBytes: Int, mode: Int): AudioTrack {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val format = AudioFormat.Builder()
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setSampleRate(sampleRate)
            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
            .build()
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            AudioTrack.Builder()
                .setAudioAttributes(attrs)
                .setAudioFormat(format)
                .setTransferMode(mode)
                .setBufferSizeInBytes(bufferBytes)
                .build()
        } else {
            @Suppress("DEPRECATION")
            AudioTrack(
                AudioManager.STREAM_MUSIC,
                sampleRate,
                AudioFormat.CHANNEL_OUT_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                bufferBytes,
                mode
            )
        }
    }

    private fun playAudioFileOnce(path: String, volume: Float) {
        sfxExecutor.execute {
            try {
                val mp = MediaPlayer()
                val f = File(path)
                if (f.exists()) {
                    mp.setDataSource(path)
                } else {
                    val afd = assets.openFd("flutter_assets/$path")
                    mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    afd.close()
                }
                mp.setVolume(volume.coerceIn(0f, 1f), volume.coerceIn(0f, 1f))
                mp.setOnCompletionListener { it.release() }
                mp.prepare()
                mp.start()
            } catch (_: Exception) {}
        }
    }

    private fun startBgmMediaPlayer(path: String, volume: Float) {
        stopBgmAll()
        try {
            val mp = MediaPlayer()
            val f = File(path)
            if (f.exists()) {
                mp.setDataSource(path)
            } else {
                val afd = assets.openFd("flutter_assets/$path")
                mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
            }
            mp.isLooping = true
            val v = volume.coerceIn(0f, 1f)
            mp.setVolume(v, v)
            mp.prepare()
            mp.start()
            bgmPlayer = mp
        } catch (_: Exception) {}
    }

    private fun playOneShot(pcm: ByteArray, volume: Float) {
        sfxExecutor.execute {
            var track: AudioTrack? = null
            try {
                val sampleRate = 22050
                val minBuf = AudioTrack.getMinBufferSize(
                    sampleRate,
                    AudioFormat.CHANNEL_OUT_MONO,
                    AudioFormat.ENCODING_PCM_16BIT
                )
                val bufSize = maxOf(minBuf, pcm.size)
                track = createTrack(sampleRate, bufSize, AudioTrack.MODE_STATIC)
                track.write(pcm, 0, pcm.size)
                track.setVolume(volume.coerceIn(0f, 1f))
                track.play()
                val durationMs = (pcm.size.toLong() * 1000L) / (sampleRate * 2L)
                Thread.sleep(durationMs + 60L)
            } catch (_: Exception) {
            } finally {
                try {
                    track?.stop()
                    track?.release()
                } catch (_: Exception) {}
            }
        }
    }

    private fun startBgmLoop(pcm: ByteArray, volume: Float) {
        stopBgmAll()
        bgmPlaying = true
        bgmThread = Thread {
            try {
                val sampleRate = 22050
                val minBuf = AudioTrack.getMinBufferSize(
                    sampleRate,
                    AudioFormat.CHANNEL_OUT_MONO,
                    AudioFormat.ENCODING_PCM_16BIT
                )
                val track = createTrack(sampleRate, maxOf(minBuf, 8192), AudioTrack.MODE_STREAM)
                bgmTrack = track
                track.setVolume(volume.coerceIn(0f, 1f))
                track.play()
                while (bgmPlaying) {
                    var offset = 0
                    while (bgmPlaying && offset < pcm.size) {
                        val chunk = minOf(4096, pcm.size - offset)
                        val written = track.write(pcm, offset, chunk)
                        if (written <= 0) break
                        offset += written
                    }
                }
            } catch (_: Exception) {}
        }.apply {
            isDaemon = true
            start()
        }
    }

    private fun stopBgmAll() {
        bgmPlaying = false
        try {
            bgmTrack?.pause()
            bgmTrack?.flush()
            bgmTrack?.stop()
            bgmTrack?.release()
        } catch (_: Exception) {}
        bgmTrack = null
        bgmThread = null

        try {
            bgmPlayer?.stop()
            bgmPlayer?.release()
        } catch (_: Exception) {}
        bgmPlayer = null
    }

    override fun onDestroy() {
        stopBgmAll()
        sfxExecutor.shutdownNow()
        super.onDestroy()
    }
}
