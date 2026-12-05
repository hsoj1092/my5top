package com.my5top.commute

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.core.app.NotificationCompat
import java.util.Locale

object CommuteAlertHelper {
    const val CHANNEL_LIVE_RIDE = "my5top_live_ride"
    const val CHANNEL_STOP_ALERT = "my5top_stop_alert_v2"
    const val CHANNEL_TRACK_ALERT = "my5top_track_alert_v2"
    const val CHANNEL_ARRIVAL_ALARM = "my5top_arrival_alarm_v2"

    const val NOTIF_ID_LIVE_RIDE = 5001
    private const val VOLUME_CHANGED_ACTION = "android.media.VOLUME_CHANGED_ACTION"

    private val mainHandler = Handler(Looper.getMainLooper())
    private val audioLock = Any()

    private var activeMediaPlayer: MediaPlayer? = null
    private var activeStopRunnable: Runnable? = null
    private var activeFocusRequest: AudioFocusRequest? = null
    private var activeNoisyReceiver: BroadcastReceiver? = null
    private var activeVolumeReceiver: BroadcastReceiver? = null
    private var activeAudioDeviceCallback: AudioDeviceCallback? = null
    private var activeAudioAppContext: Context? = null
    private var activeArrivalNotifId: Int? = null

    @Volatile
    private var arrivalAlarmRinging: Boolean = false

    @Volatile
    var onAlarmDismissedCallback: (() -> Unit)? = null

    // Lazy Android TextToSpeech engine for headphone-only voice narration
    private var ttsEngine: TextToSpeech? = null
    private var ttsReady: Boolean = false
    private var ttsInitializing: Boolean = false
    private var pendingTtsText: String? = null
    private var pendingTtsPreferJapaneseFemale: Boolean = true
    private var activeVoiceStopRunnable: Runnable? = null
    private var activeVoiceUtteranceId: String? = null

    fun isAlarmRinging(): Boolean = arrivalAlarmRinging

    fun ensureNotificationChannels(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            val rideChannel = NotificationChannel(
                CHANNEL_LIVE_RIDE,
                "Live Ride Progress",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Persistent live train stop countdown & ETA"
                setShowBadge(false)
            }

            // Alert channels are silent at the OS-channel level so audio NEVER leaks to phone speakers;
            // vibration is triggered directly and alarm/voice audio is routed strictly to headphones.
            val stopChannel = NotificationChannel(
                CHANNEL_STOP_ALERT,
                "Stop Countdown Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Alerts per stop or when X stops away from destination"
                setSound(null, null)
                enableVibration(false)
            }

            val trackChannel = NotificationChannel(
                CHANNEL_TRACK_ALERT,
                "Track Assignment Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Immediate alert & headphone voice when your NJ Transit track number is posted"
                setSound(null, null)
                enableVibration(false)
            }

            val arrivalChannel = NotificationChannel(
                CHANNEL_ARRIVAL_ALARM,
                "Destination Wake-Up Alarm",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Headphone-only arrival alarm & 1-min approaching voice alert"
                setSound(null, null)
                enableVibration(false)
            }

            nm.createNotificationChannels(
                listOf(rideChannel, stopChannel, trackChannel, arrivalChannel)
            )
        }
    }

    fun createLaunchPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getActivity(context, 0, intent, flags)
    }

    private fun createDismissAlarmPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, AlarmDismissReceiver::class.java).apply {
            action = CommuteForegroundService.ACTION_DISMISS_ALARM
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, 5009, intent, flags)
    }

    fun buildOngoingProgressNotification(
        context: Context,
        title: String,
        body: String,
        subText: String,
        passedStops: Int,
        totalStops: Int,
        stopActionLabel: String? = null,
        stopActionPendingIntent: PendingIntent? = null,
        indeterminate: Boolean = false
    ): Notification {
        ensureNotificationChannels(context)
        val safeTotal = if (totalStops < 1) 1 else totalStops
        val safePassed = passedStops.coerceIn(0, safeTotal)

        val builder = NotificationCompat.Builder(context, CHANNEL_LIVE_RIDE)
            .setSmallIcon(android.R.drawable.ic_dialog_map)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setSubText(subText)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(createLaunchPendingIntent(context))
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_NAVIGATION)

        if (!indeterminate) {
            builder.setProgress(safeTotal, safePassed, false)
        }

        if (stopActionLabel != null && stopActionPendingIntent != null) {
            builder.addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                stopActionLabel,
                stopActionPendingIntent
            )
        }

        return builder.build()
    }

    fun showRideProgressNotification(
        context: Context,
        title: String,
        body: String,
        subText: String,
        passedStops: Int,
        totalStops: Int
    ) {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val notif = buildOngoingProgressNotification(
                context = context,
                title = title,
                body = body,
                subText = subText,
                passedStops = passedStops,
                totalStops = totalStops
            )
            nm.notify(NOTIF_ID_LIVE_RIDE, notif)
        } catch (_: Throwable) {}
    }

    fun cancelRideProgressNotification(context: Context) {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.cancel(NOTIF_ID_LIVE_RIDE)
        } catch (_: Throwable) {}
    }

    /**
     * Returns true ONLY when personal headphones / earbuds / headset (wired, USB,
     * Bluetooth A2DP/SCO, BLE Headset, or Hearing Aid) are actively connected as
     * audio outputs. Never returns true for phone speakers or earpiece.
     */
    fun isHeadphonesConnected(context: Context): Boolean {
        return try {
            val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val outputs = am.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
                for (dev in outputs) {
                    val type = dev.type
                    if (type == AudioDeviceInfo.TYPE_WIRED_HEADSET ||
                        type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES ||
                        type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                        type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO ||
                        type == AudioDeviceInfo.TYPE_USB_HEADSET
                    ) {
                        return true
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P &&
                        type == AudioDeviceInfo.TYPE_HEARING_AID
                    ) {
                        return true
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                        type == AudioDeviceInfo.TYPE_BLE_HEADSET
                    ) {
                        return true
                    }
                }
                false
            } else {
                @Suppress("DEPRECATION")
                am.isWiredHeadsetOn || am.isBluetoothA2dpOn || am.isBluetoothScoOn
            }
        } catch (_: Throwable) {
            false
        }
    }

    /**
     * Returns true when the phone would otherwise silence notification audio
     * (Ringer Mode Vibrate or Silent, notification stream volume 0, or DND).
     */
    fun isPhoneSilentOrVibrate(context: Context): Boolean {
        return try {
            val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
            val ringer = am.ringerMode
            if (ringer == AudioManager.RINGER_MODE_SILENT ||
                ringer == AudioManager.RINGER_MODE_VIBRATE
            ) {
                return true
            }
            if (am.getStreamVolume(AudioManager.STREAM_NOTIFICATION) == 0) {
                return true
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                val filter = nm?.currentInterruptionFilter ?: NotificationManager.INTERRUPTION_FILTER_ALL
                if (filter != NotificationManager.INTERRUPTION_FILTER_ALL &&
                    filter != NotificationManager.INTERRUPTION_FILTER_UNKNOWN
                ) {
                    return true
                }
            }
            false
        } catch (_: Throwable) {
            false
        }
    }

    fun showCommuteAlertNotification(
        context: Context,
        id: Int,
        type: String,
        title: String,
        body: String,
        vibrate: Boolean,
        headphoneAudioBypass: Boolean = true,
        alarmDurationSeconds: Int = 30,
        voiceText: String? = null
    ) {
        try {
            ensureNotificationChannels(context)
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channelId = when (type) {
                "track" -> CHANNEL_TRACK_ALERT
                "arrival", "approaching" -> CHANNEL_ARRIVAL_ALARM
                else -> CHANNEL_STOP_ALERT
            }

            val builder = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(android.R.drawable.ic_popup_reminder)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setAutoCancel(true)
                .setSilent(true)
                .setContentIntent(createLaunchPendingIntent(context))
                .setPriority(NotificationCompat.PRIORITY_HIGH)

            if (type == "arrival") {
                val dismissPi = createDismissAlarmPendingIntent(context)
                builder
                    .setCategory(NotificationCompat.CATEGORY_ALARM)
                    .setDeleteIntent(dismissPi)
                    .addAction(
                        android.R.drawable.ic_menu_close_clear_cancel,
                        "Dismiss Alarm",
                        dismissPi
                    )
            }

            nm.notify(id, builder.build())

            val headphonesOn = isHeadphonesConnected(context)
            val safeAlarmDurationSec = alarmDurationSeconds.coerceIn(5, 120)

            if (type == "arrival") {
                synchronized(audioLock) {
                    activeArrivalNotifId = id
                }
                if (vibrate) {
                    triggerVibration(context, type, loop = headphonesOn)
                }
                // Strict headphone-only arrival alarm: loops for configured duration (default 30s),
                // overrides current media via AUDIOFOCUS_GAIN_TRANSIENT, and stops on Dismiss or Volume key.
                if (headphoneAudioBypass && headphonesOn) {
                    playHeadphoneArrivalAlarm(context, safeAlarmDurationSec)
                }
                return
            }

            if (vibrate) {
                triggerVibration(context, type, loop = false)
            }

            // Headphone-only voice narration for Track Boarding ("Train is boarding on track X.")
            // and 1-min Approaching ("The train will be arriving shortly.") — overrides current media!
            val spoken = voiceText?.trim().orEmpty()
            if (spoken.isNotEmpty() && headphoneAudioBypass && headphonesOn) {
                speakHeadphoneVoice(
                    context = context,
                    text = spoken,
                    preferJapaneseFemaleVoice = true
                )
                return
            }

            // Brief headphone-only chime for non-voice actionable alerts (e.g. X stops away)
            if (headphoneAudioBypass && type != "info" && headphonesOn) {
                playHeadphoneBriefTone(context, type)
            }
        } catch (_: Throwable) {}
    }

    /**
     * Immediately silences any active arrival alarm, voice announcement, and vibration,
     * cancels the arrival notification, and notifies the Flutter UI if attached.
     */
    fun dismissActiveAlarm(context: Context) {
        val appCtx = context.applicationContext
        val notifIdToCancel: Int?
        val wasRinging: Boolean
        synchronized(audioLock) {
            wasRinging = arrivalAlarmRinging || activeMediaPlayer != null || activeVoiceUtteranceId != null
            notifIdToCancel = activeArrivalNotifId
            activeArrivalNotifId = null
            releaseActiveAudioLocked()
        }
        cancelVibration(appCtx)
        if (notifIdToCancel != null) {
            try {
                val nm = appCtx.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                nm?.cancel(notifIdToCancel)
            } catch (_: Throwable) {}
        }
        if (wasRinging) {
            mainHandler.post {
                try {
                    onAlarmDismissedCallback?.invoke()
                } catch (_: Throwable) {}
            }
        }
    }

    /**
     * Plays a looping alarm tone strictly via AudioAttributes.USAGE_MEDIA while headphones
     * are connected, pausing current media (AUDIOFOCUS_GAIN_TRANSIENT) just like an alarm,
     * and stopping immediately on Dismiss, Volume Up/Down press, timeout, or headphone unplug.
     */
    private fun playHeadphoneArrivalAlarm(context: Context, durationSeconds: Int) {
        val appCtx = context.applicationContext
        val am = appCtx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return

        if (!isHeadphonesConnected(appCtx)) return

        val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            ?: return

        val maxDurationMs = durationSeconds.coerceIn(5, 120) * 1000L

        mainHandler.post {
            synchronized(audioLock) {
                releaseActiveAudioLocked()

                if (!isHeadphonesConnected(appCtx)) return@synchronized

                val audioAttrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()

                requestTransientMediaOverrideLocked(am, audioAttrs)
                registerHeadphoneDisconnectGuardsLocked(appCtx, am)
                registerVolumeDismissReceiverLocked(appCtx)
                activeAudioAppContext = appCtx

                try {
                    val player = MediaPlayer().apply {
                        setAudioAttributes(audioAttrs)
                        setDataSource(appCtx, soundUri)
                        isLooping = true
                        setOnErrorListener { _, _, _ ->
                            dismissActiveAlarm(appCtx)
                            true
                        }
                        prepare()
                    }

                    if (!isHeadphonesConnected(appCtx)) {
                        try {
                            player.release()
                        } catch (_: Throwable) {}
                        releaseActiveAudioLocked()
                        return@synchronized
                    }

                    activeMediaPlayer = player
                    arrivalAlarmRinging = true
                    player.start()

                    val stopTask = Runnable {
                        dismissActiveAlarm(appCtx)
                    }
                    activeStopRunnable = stopTask
                    mainHandler.postDelayed(stopTask, maxDurationMs)
                } catch (_: Throwable) {
                    releaseActiveAudioLocked()
                }
            }
        }
    }

    /**
     * Plays a brief non-looping notification tone strictly through headphones.
     */
    private fun playHeadphoneBriefTone(context: Context, type: String) {
        val appCtx = context.applicationContext
        val am = appCtx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return

        if (!isHeadphonesConnected(appCtx)) return

        val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION) ?: return
        val maxDurationMs = when (type) {
            "approaching" -> 2600L
            else -> 2400L
        }

        mainHandler.post {
            synchronized(audioLock) {
                if (arrivalAlarmRinging) return@synchronized
                releaseActiveAudioLocked()

                if (!isHeadphonesConnected(appCtx)) return@synchronized

                val audioAttrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()

                requestTransientMediaOverrideLocked(am, audioAttrs)
                registerHeadphoneDisconnectGuardsLocked(appCtx, am)
                activeAudioAppContext = appCtx

                try {
                    val player = MediaPlayer().apply {
                        setAudioAttributes(audioAttrs)
                        setDataSource(appCtx, soundUri)
                        isLooping = false
                        setOnCompletionListener {
                            synchronized(audioLock) {
                                releaseActiveAudioLocked()
                            }
                        }
                        setOnErrorListener { _, _, _ ->
                            synchronized(audioLock) {
                                releaseActiveAudioLocked()
                            }
                            true
                        }
                        prepare()
                    }

                    if (!isHeadphonesConnected(appCtx)) {
                        try {
                            player.release()
                        } catch (_: Throwable) {}
                        releaseActiveAudioLocked()
                        return@synchronized
                    }

                    activeMediaPlayer = player
                    player.start()

                    val stopTask = Runnable {
                        synchronized(audioLock) {
                            releaseActiveAudioLocked()
                        }
                    }
                    activeStopRunnable = stopTask
                    mainHandler.postDelayed(stopTask, maxDurationMs)
                } catch (_: Throwable) {
                    releaseActiveAudioLocked()
                }
            }
        }
    }

    /**
     * Speaks a voice announcement strictly through connected headphones using Android TTS,
     * overriding/pausing current media via AUDIOFOCUS_GAIN_TRANSIENT and resuming media once finished.
     * Prefers an installed Japanese female voice speaking English, falling back cleanly to a soft
     * female English voice.
     */
    fun speakHeadphoneVoice(
        context: Context,
        text: String,
        preferJapaneseFemaleVoice: Boolean = true
    ) {
        val cleanText = text.trim()
        if (cleanText.isEmpty()) return
        val appCtx = context.applicationContext
        if (!isHeadphonesConnected(appCtx)) return

        mainHandler.post {
            synchronized(audioLock) {
                if (arrivalAlarmRinging) return@synchronized
                if (!isHeadphonesConnected(appCtx)) return@synchronized

                pendingTtsText = cleanText
                pendingTtsPreferJapaneseFemale = preferJapaneseFemaleVoice

                if (ttsReady && ttsEngine != null) {
                    speakPendingTextLocked(appCtx)
                } else if (!ttsInitializing) {
                    ttsInitializing = true
                    try {
                        ttsEngine = TextToSpeech(appCtx) { status ->
                            mainHandler.post {
                                synchronized(audioLock) {
                                    ttsInitializing = false
                                    if (status == TextToSpeech.SUCCESS) {
                                        ttsReady = true
                                        attachTtsProgressListenerLocked(appCtx)
                                        if (pendingTtsText != null && isHeadphonesConnected(appCtx)) {
                                            speakPendingTextLocked(appCtx)
                                        }
                                    } else {
                                        ttsReady = false
                                        pendingTtsText = null
                                    }
                                }
                            }
                        }
                    } catch (_: Throwable) {
                        ttsInitializing = false
                        ttsReady = false
                        pendingTtsText = null
                    }
                }
            }
        }
    }

    private fun attachTtsProgressListenerLocked(appCtx: Context) {
        val tts = ttsEngine ?: return
        tts.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {}

            override fun onDone(utteranceId: String?) {
                mainHandler.post {
                    synchronized(audioLock) {
                        if (activeVoiceUtteranceId == utteranceId) {
                            releaseActiveAudioLocked()
                        }
                    }
                }
            }

            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) {
                mainHandler.post {
                    synchronized(audioLock) {
                        if (activeVoiceUtteranceId == utteranceId) {
                            releaseActiveAudioLocked()
                        }
                    }
                }
            }

            override fun onError(utteranceId: String?, errorCode: Int) {
                mainHandler.post {
                    synchronized(audioLock) {
                        if (activeVoiceUtteranceId == utteranceId) {
                            releaseActiveAudioLocked()
                        }
                    }
                }
            }

            override fun onStop(utteranceId: String?, interrupted: Boolean) {
                mainHandler.post {
                    synchronized(audioLock) {
                        if (activeVoiceUtteranceId == utteranceId) {
                            releaseActiveAudioLocked()
                        }
                    }
                }
            }
        })
    }

    private fun configureVoicePersonaLocked(tts: TextToSpeech, preferJapaneseFemale: Boolean) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                val voices = tts.voices
                if (voices != null && voices.isNotEmpty()) {
                    if (preferJapaneseFemale) {
                        val jpVoices = voices.filter { v ->
                            v.locale.language.equals("ja", ignoreCase = true) &&
                                !v.isNetworkConnectionRequired
                        }
                        val bestJpFemale = jpVoices.firstOrNull { v ->
                            val n = v.name.lowercase(Locale.ROOT)
                            (n.contains("jab") || n.contains("jac") || n.contains("female") ||
                                n.contains("kyoko") || n.contains("haruka") || n.contains("mizuki") ||
                                n.contains("nanami") || n.contains("f00")) &&
                                !n.contains("male") && !n.contains("jad") && !n.contains("htm")
                        } ?: jpVoices.firstOrNull { v ->
                            val n = v.name.lowercase(Locale.ROOT)
                            !n.contains("male") && !n.contains("jad") && !n.contains("htm")
                        }
                        if (bestJpFemale != null) {
                            tts.voice = bestJpFemale
                            tts.setPitch(1.05f)
                            tts.setSpeechRate(0.93f)
                            return
                        }
                    }

                    // Fallback to a clear soft female English voice
                    val enVoices = voices.filter { v ->
                        v.locale.language.equals("en", ignoreCase = true) &&
                            !v.isNetworkConnectionRequired
                    }
                    val bestEnFemale = enVoices.firstOrNull { v ->
                        val n = v.name.lowercase(Locale.ROOT)
                        (n.contains("sfg") || n.contains("tpf") || n.contains("iob") ||
                            n.contains("tpc") || n.contains("female") || n.contains("f00")) &&
                            !n.contains("male")
                    }
                    if (bestEnFemale != null) {
                        tts.voice = bestEnFemale
                        tts.setPitch(1.10f)
                        tts.setSpeechRate(0.94f)
                        return
                    }
                }
            }
            tts.language = Locale.US
            tts.setPitch(1.10f)
            tts.setSpeechRate(0.94f)
        } catch (_: Throwable) {
            try {
                tts.language = Locale.US
            } catch (_: Throwable) {}
        }
    }

    private fun speakPendingTextLocked(appCtx: Context) {
        val text = pendingTtsText ?: return
        val preferJp = pendingTtsPreferJapaneseFemale
        pendingTtsText = null

        val tts = ttsEngine ?: return
        val am = appCtx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        if (!isHeadphonesConnected(appCtx)) return

        releaseActiveAudioLocked()
        if (!isHeadphonesConnected(appCtx)) return

        val speechAttrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()

        requestTransientMediaOverrideLocked(am, speechAttrs)
        registerHeadphoneDisconnectGuardsLocked(appCtx, am)
        activeAudioAppContext = appCtx

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                tts.setAudioAttributes(speechAttrs)
            }
            configureVoicePersonaLocked(tts, preferJp)

            val utteranceId = "my5top_voice_${System.currentTimeMillis()}"
            activeVoiceUtteranceId = utteranceId

            val params = Bundle().apply {
                putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, AudioManager.STREAM_MUSIC)
                putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)
            }

            if (!isHeadphonesConnected(appCtx)) {
                releaseActiveAudioLocked()
                return
            }

            tts.speak(text, TextToSpeech.QUEUE_FLUSH, params, utteranceId)

            val safetyStop = Runnable {
                synchronized(audioLock) {
                    if (activeVoiceUtteranceId == utteranceId) {
                        releaseActiveAudioLocked()
                    }
                }
            }
            activeVoiceStopRunnable = safetyStop
            mainHandler.postDelayed(safetyStop, 12_000L)
        } catch (_: Throwable) {
            releaseActiveAudioLocked()
        }
    }

    private fun requestTransientMediaOverrideLocked(am: AudioManager, audioAttrs: AudioAttributes) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val focusReq = AudioFocusRequest.Builder(
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
                )
                    .setAudioAttributes(audioAttrs)
                    .setAcceptsDelayedFocusGain(false)
                    .setWillPauseWhenDucked(false)
                    .build()
                am.requestAudioFocus(focusReq)
                activeFocusRequest = focusReq
            } else {
                @Suppress("DEPRECATION")
                am.requestAudioFocus(
                    null,
                    AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
                )
            }
        } catch (_: Throwable) {}
    }

    private fun registerHeadphoneDisconnectGuardsLocked(appCtx: Context, am: AudioManager) {
        val noisyReceiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context?, intent: Intent?) {
                if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) {
                    dismissActiveAlarm(appCtx)
                }
            }
        }
        try {
            val filter = IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                appCtx.registerReceiver(noisyReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                appCtx.registerReceiver(noisyReceiver, filter)
            }
            activeNoisyReceiver = noisyReceiver
        } catch (_: Throwable) {}

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val callback = object : AudioDeviceCallback() {
                    override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>?) {
                        if (!isHeadphonesConnected(appCtx)) {
                            dismissActiveAlarm(appCtx)
                        }
                    }
                }
                am.registerAudioDeviceCallback(callback, mainHandler)
                activeAudioDeviceCallback = callback
            } catch (_: Throwable) {}
        }
    }

    private fun registerVolumeDismissReceiverLocked(appCtx: Context) {
        val volReceiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context?, intent: Intent?) {
                if (intent?.action == VOLUME_CHANGED_ACTION && arrivalAlarmRinging) {
                    dismissActiveAlarm(appCtx)
                }
            }
        }
        try {
            val filter = IntentFilter(VOLUME_CHANGED_ACTION)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                appCtx.registerReceiver(volReceiver, filter, Context.RECEIVER_EXPORTED)
            } else {
                appCtx.registerReceiver(volReceiver, filter)
            }
            activeVolumeReceiver = volReceiver
        } catch (_: Throwable) {}
    }

    private fun releaseActiveAudioLocked() {
        arrivalAlarmRinging = false

        activeStopRunnable?.let { mainHandler.removeCallbacks(it) }
        activeStopRunnable = null

        activeVoiceStopRunnable?.let { mainHandler.removeCallbacks(it) }
        activeVoiceStopRunnable = null

        if (activeVoiceUtteranceId != null) {
            activeVoiceUtteranceId = null
            try {
                ttsEngine?.stop()
            } catch (_: Throwable) {}
        }

        activeMediaPlayer?.let { player ->
            try {
                if (player.isPlaying) {
                    player.stop()
                }
            } catch (_: Throwable) {}
            try {
                player.release()
            } catch (_: Throwable) {}
        }
        activeMediaPlayer = null

        val ctx = activeAudioAppContext
        activeNoisyReceiver?.let { receiver ->
            try {
                ctx?.unregisterReceiver(receiver)
            } catch (_: Throwable) {}
        }
        activeNoisyReceiver = null

        activeVolumeReceiver?.let { receiver ->
            try {
                ctx?.unregisterReceiver(receiver)
            } catch (_: Throwable) {}
        }
        activeVolumeReceiver = null

        if (ctx != null) {
            try {
                val am = ctx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    activeAudioDeviceCallback?.let { cb ->
                        try {
                            am?.unregisterAudioDeviceCallback(cb)
                        } catch (_: Throwable) {}
                    }
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    activeFocusRequest?.let { am?.abandonAudioFocusRequest(it) }
                } else {
                    @Suppress("DEPRECATION")
                    am?.abandonAudioFocus(null)
                }
            } catch (_: Throwable) {}
        }
        activeAudioDeviceCallback = null
        activeFocusRequest = null
        activeAudioAppContext = null
    }

    fun triggerVibration(context: Context, type: String, loop: Boolean = false) {
        try {
            val pattern = when (type) {
                "arrival" -> longArrayOf(0, 450, 250, 450, 600)
                "approaching" -> longArrayOf(0, 260, 120, 320)
                "track" -> longArrayOf(0, 250, 120, 350)
                else -> longArrayOf(0, 180, 100, 180)
            }
            val repeatIndex = if (loop && type == "arrival") 0 else -1
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vm.defaultVibrator.vibrate(VibrationEffect.createWaveform(pattern, repeatIndex))
            } else {
                @Suppress("DEPRECATION")
                val v = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    v.vibrate(VibrationEffect.createWaveform(pattern, repeatIndex))
                } else {
                    @Suppress("DEPRECATION")
                    v.vibrate(pattern, repeatIndex)
                }
            }
        } catch (_: Throwable) {}
    }

    fun cancelVibration(context: Context) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vm.defaultVibrator.cancel()
            } else {
                @Suppress("DEPRECATION")
                val v = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                v.cancel()
            }
        } catch (_: Throwable) {}
    }
}
