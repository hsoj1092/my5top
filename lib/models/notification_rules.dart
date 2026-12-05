class NotificationRules {
  final bool notifyEveryStop;
  final int startNotifyingStopsAway; // e.g., 2 stops away
  final bool notifyOnTrackAssigned;
  final bool finalWakeUpAlarm;
  final double gpsStationRadiusMeters; // e.g., 550m geofence radius
  final bool vibrateOnAlerts;
  final bool headphoneAudioBypass; // Play alert sound in headphones even when phone is on Vibrate/Silent
  final int arrivalAlarmDurationSeconds; // Default 30s looping headphone arrival alarm
  final bool voiceAnnouncementsEnabled; // Narrate track boarding & 1-min approaching alert in headphones
  final String mascotPersonality; // 'mygo' (cool/band), 'sakura' (genki conductor)

  const NotificationRules({
    this.notifyEveryStop = false,
    this.startNotifyingStopsAway = 2,
    this.notifyOnTrackAssigned = true,
    this.finalWakeUpAlarm = true,
    this.gpsStationRadiusMeters = 550.0,
    this.vibrateOnAlerts = true,
    this.headphoneAudioBypass = true,
    this.arrivalAlarmDurationSeconds = 30,
    this.voiceAnnouncementsEnabled = true,
    this.mascotPersonality = 'mygo',
  });

  NotificationRules copyWith({
    bool? notifyEveryStop,
    int? startNotifyingStopsAway,
    bool? notifyOnTrackAssigned,
    bool? finalWakeUpAlarm,
    double? gpsStationRadiusMeters,
    bool? vibrateOnAlerts,
    bool? headphoneAudioBypass,
    int? arrivalAlarmDurationSeconds,
    bool? voiceAnnouncementsEnabled,
    String? mascotPersonality,
  }) {
    return NotificationRules(
      notifyEveryStop: notifyEveryStop ?? this.notifyEveryStop,
      startNotifyingStopsAway:
          startNotifyingStopsAway ?? this.startNotifyingStopsAway,
      notifyOnTrackAssigned:
          notifyOnTrackAssigned ?? this.notifyOnTrackAssigned,
      finalWakeUpAlarm: true,
      gpsStationRadiusMeters:
          gpsStationRadiusMeters ?? this.gpsStationRadiusMeters,
      vibrateOnAlerts: vibrateOnAlerts ?? this.vibrateOnAlerts,
      headphoneAudioBypass: headphoneAudioBypass ?? this.headphoneAudioBypass,
      arrivalAlarmDurationSeconds:
          (arrivalAlarmDurationSeconds ?? this.arrivalAlarmDurationSeconds)
              .clamp(5, 120),
      voiceAnnouncementsEnabled:
          voiceAnnouncementsEnabled ?? this.voiceAnnouncementsEnabled,
      mascotPersonality: mascotPersonality ?? this.mascotPersonality,
    );
  }

  Map<String, dynamic> toJson() => {
        'notifyEveryStop': notifyEveryStop,
        'startNotifyingStopsAway': startNotifyingStopsAway,
        'notifyOnTrackAssigned': notifyOnTrackAssigned,
        'finalWakeUpAlarm': true,
        'gpsStationRadiusMeters': gpsStationRadiusMeters,
        'vibrateOnAlerts': vibrateOnAlerts,
        'headphoneAudioBypass': headphoneAudioBypass,
        'arrivalAlarmDurationSeconds': arrivalAlarmDurationSeconds,
        'voiceAnnouncementsEnabled': voiceAnnouncementsEnabled,
        'mascotPersonality': mascotPersonality,
      };

  factory NotificationRules.fromJson(Map<String, dynamic> json) {
    return NotificationRules(
      notifyEveryStop: json['notifyEveryStop'] == true,
      startNotifyingStopsAway:
          (json['startNotifyingStopsAway'] as num?)?.toInt().clamp(1, 10) ?? 2,
      notifyOnTrackAssigned: json['notifyOnTrackAssigned'] != false,
      finalWakeUpAlarm: true,
      gpsStationRadiusMeters:
          (json['gpsStationRadiusMeters'] as num?)?.toDouble() ?? 550.0,
      vibrateOnAlerts: json['vibrateOnAlerts'] != false,
      headphoneAudioBypass: json['headphoneAudioBypass'] != false,
      arrivalAlarmDurationSeconds:
          (json['arrivalAlarmDurationSeconds'] as num?)?.toInt().clamp(5, 120) ??
              30,
      voiceAnnouncementsEnabled: json['voiceAnnouncementsEnabled'] != false,
      mascotPersonality: (json['mascotPersonality'] ?? 'mygo').toString(),
    );
  }
}
