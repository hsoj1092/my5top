import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../services/njt_api_service.dart';
import '../theme/anime_theme.dart';
import '../widgets/animated_train_timeline.dart';
import '../widgets/anime_mascot_banner.dart';

class ActiveRideScreen extends StatefulWidget {
  static const String routeName = '/active-ride';

  static Route<void> route() {
    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: routeName),
      builder: (_) => const ActiveRideScreen(),
    );
  }

  const ActiveRideScreen({super.key});

  @override
  State<ActiveRideScreen> createState() => _ActiveRideScreenState();
}

class _ActiveRideScreenState extends State<ActiveRideScreen> {
  bool _notifZippyExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        final pal = appState.palette;
        final trip = appState.activeRideTrain;

        if (trip == null) {
          return Scaffold(
            backgroundColor: pal.scaffoldBg,
            appBar: AppBar(title: const Text('Active Commute')),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.train_outlined,
                    size: 56,
                    color: pal.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No active train ride right now.',
                    style: TextStyle(color: pal.textSecondary, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: const Text('Back to Departures'),
                  ),
                ],
              ),
            ),
          );
        }

        final rem = appState.stopsRemaining;
        final rules = appState.notificationRules;
        final nextStop = appState.nextUpcomingStop;
        final distDestMeters = appState.distanceToDestinationMeters;
        final etaSec = appState.estimatedSecondsToDestination;
        final isUrgent = rem <= rules.startNotifyingStopsAway ||
            appState.hasFiredApproachingAlert ||
            appState.hasFiredArrivingAlert;
        final lastUpdatedStamp = NjtApiService.formatDateAndTimeHms(
          appState.lastRideUpdateDateTime,
        );
        final distLabel = distDestMeters != null
            ? (distDestMeters >= 1000.0
                ? '${(distDestMeters / 1609.34).toStringAsFixed(1)} mi'
                : '${distDestMeters.round()}m')
            : null;
        final etaHeadline = rem == 0
            ? 'Arrived (${appState.liveEstimatedArrivalFormatted})'
            : (etaSec != null
                ? 'ETA ~${appState.formattedEtaCountdown} (${appState.liveEstimatedArrivalFormatted})'
                : 'ETA ${trip.arrivalTime} at ${appState.destinationStation.shortName}');

        final mascotMsg = pal.mascotLineForState(
          isRiding: true,
          watchedTrainId: appState.watchedTrainId,
          activeTrainId: trip.trainId,
          originShort: appState.originStation.shortName,
          destShort: appState.destinationStation.shortName,
          stopsRemaining: rem,
          track: trip.track,
        );

        return Scaffold(
          backgroundColor: pal.scaffoldBg,
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: pal.primaryAccent.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'LIVE RIDE #${trip.trainId}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: pal.primaryAccent,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '→ ${appState.destinationStation.shortName}',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: pal.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              if (trip.hasTrack)
                Container(
                  margin: const EdgeInsets.only(right: 14),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: pal.trackBadgeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'TRK ${trip.track}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: pal.trackBadgeText,
                    ),
                  ),
                ),
            ],
          ),
          body: Stack(
            children: [
              SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    28 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero Stops Remaining & Live ETA Counter Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isUrgent
                                ? [
                                    pal.urgentColor.withOpacity(0.22),
                                    pal.cardBg,
                                  ]
                                : [
                                    pal.primaryAccent.withOpacity(0.20),
                                    pal.cardBg,
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color:
                                isUrgent ? pal.urgentColor : pal.primaryAccent,
                            width: 1.6,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Big Stops Away Circle
                                Container(
                                  width: 88,
                                  height: 88,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: (isUrgent
                                            ? pal.urgentColor
                                            : pal.primaryAccent)
                                        .withOpacity(0.18),
                                    border: Border.all(
                                      color: isUrgent
                                          ? pal.urgentColor
                                          : pal.primaryAccent,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$rem',
                                        style: TextStyle(
                                          fontSize: 34,
                                          height: 1.0,
                                          fontWeight: FontWeight.w900,
                                          color: isUrgent
                                              ? pal.urgentColor
                                              : pal.primaryAccent,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        rem == 1 ? 'STOP LEFT' : 'STOPS LEFT',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: pal.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        rem == 0
                                            ? 'Arrived at ${appState.destinationStation.shortName}!'
                                            : 'Next: ${nextStop?.stationName ?? appState.destinationStation.shortName}',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: pal.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.schedule_rounded,
                                            size: 15,
                                            color: isUrgent
                                                ? pal.urgentColor
                                                : pal.primaryAccent,
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              etaHeadline,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: pal.textPrimary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (distLabel != null) ...[
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.place_rounded,
                                              size: 14,
                                              color: pal.successColor,
                                            ),
                                            const SizedBox(width: 5),
                                            Expanded(
                                              child: Text(
                                                '$distLabel to ${appState.destinationStation.shortName}',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: pal.textSecondary,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Clean Updated Timestamp + Alert Threshold Bar (No backend clutter)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: pal.scaffoldBg.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.sync_rounded,
                                          size: 13,
                                          color: pal.successColor,
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            'Updated: $lastUpdatedStamp (${appState.pollCountdownSeconds}s)',
                                            style: TextStyle(
                                              fontSize: 11.2,
                                              fontWeight: FontWeight.w700,
                                              color: pal.textSecondary,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Alert ≤ ${rules.startNotifyingStopsAway} ${rules.startNotifyingStopsAway == 1 ? "stop" : "stops"}',
                                    style: TextStyle(
                                      fontSize: 11.2,
                                      fontWeight: FontWeight.w800,
                                      color: pal.trackBadgeBg,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Mascot Status Banner
                      AnimeMascotBanner(
                        palette: pal,
                        message: mascotMsg,
                        isExcited: isUrgent,
                        isRiding: true,
                        onToggleThemeStyle: () {
                          appState.setAnimeThemeStyle(
                            pal.id == 'mygo' ? 'sakura' : 'mygo',
                          );
                        },
                      ),
                      const SizedBox(height: 14),

                      // Interactive Commute Simulator Controls (ONLY visible when Dev Test Mode is ON)
                      if (appState.devTestMode) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: pal.cardBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: pal.cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.sports_esports_rounded,
                                    size: 18,
                                    color: pal.secondaryAccent,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Ride & Alert Simulator (Dev Test Mode)',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: pal.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Step through stops or preview final arrival alerts',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: pal.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: rem > 0
                                          ? () => appState.simulateNextStop()
                                          : null,
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 11,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.skip_next_rounded,
                                        size: 18,
                                      ),
                                      label: const Text(
                                        '+1 Stop',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: rem > 0
                                          ? () =>
                                              appState.toggleAutoSimulateRide()
                                          : null,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            appState.isAutoSimulating
                                                ? pal.urgentColor
                                                : pal.secondaryAccent,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 11,
                                        ),
                                      ),
                                      icon: Icon(
                                        appState.isAutoSimulating
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        appState.isAutoSimulating
                                            ? 'Pause Sim'
                                            : 'Auto-Play Ride',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          appState.simulateApproachingAlert(),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 9,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.hourglass_bottom_rounded,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Test 1m Alert',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          appState.simulateArrivingAlert(),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: pal.urgentColor,
                                        side: BorderSide(
                                          color:
                                              pal.urgentColor.withOpacity(0.6),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 9,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.alarm_on_rounded,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Test Arrival Alarm',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Animated Side-View Scenic Train Diorama & Stop Progression Map
                      AnimatedTrainTimeline(
                        palette: pal,
                        stops: appState.activeCommuteStops,
                        currentStopIndex: appState.currentStopIndex,
                        segmentProgress: appState.segmentProgress,
                        alertStopsAwayThreshold: rules.startNotifyingStopsAway,
                        trainId: trip.trainId,
                        track: trip.track,
                        sceneSeed: appState.rideSceneSeed,
                        variationIndex: appState.rideVariationIndex,
                      ),
                      const SizedBox(height: 14),

                      // Clean Collapsible Zippy for Customize Stop Notifications
                      Container(
                        decoration: BoxDecoration(
                          color: pal.cardBg,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: pal.cardBorder),
                        ),
                        child: Column(
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(22),
                              onTap: () {
                                setState(() {
                                  _notifZippyExpanded = !_notifZippyExpanded;
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.notifications_active_rounded,
                                      size: 19,
                                      color: pal.primaryAccent,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Customize Stop Notifications',
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w800,
                                              color: pal.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Alert ≤ ${rules.startNotifyingStopsAway} ${rules.startNotifyingStopsAway == 1 ? "stop" : "stops"} away • Every stop: ${rules.notifyEveryStop ? "ON" : "OFF"}',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: pal.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      _notifZippyExpanded
                                          ? Icons.keyboard_arrow_up_rounded
                                          : Icons.keyboard_arrow_down_rounded,
                                      color: pal.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            AnimatedCrossFade(
                              firstChild: const SizedBox.shrink(),
                              secondChild: Material(
                                type: MaterialType.transparency,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Divider(height: 16),
                                      Text(
                                        'Start alerting me when X stops away from ${appState.destinationStation.shortName}:',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: pal.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children:
                                            [1, 2, 3, 4, 5, 6].map((count) {
                                          final selected =
                                              rules.startNotifyingStopsAway ==
                                                  count;
                                          return InkWell(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            onTap: () {
                                              appState.updateNotificationRules(
                                                rules.copyWith(
                                                  startNotifyingStopsAway:
                                                      count,
                                                ),
                                              );
                                            },
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 4,
                                              ),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    width: 32,
                                                    height: 32,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: selected
                                                          ? pal.primaryAccent
                                                          : pal.scaffoldBg,
                                                      border: Border.all(
                                                        color: selected
                                                            ? pal.primaryAccent
                                                            : pal.cardBorder,
                                                        width: 1.8,
                                                      ),
                                                    ),
                                                    alignment: Alignment.center,
                                                    child: Icon(
                                                      selected
                                                          ? Icons
                                                              .notifications_active
                                                          : Icons.circle,
                                                      size: selected ? 15 : 8,
                                                      color: selected
                                                          ? const Color(
                                                              0xFF0F172A,
                                                            )
                                                          : pal.textSecondary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    '$count',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: selected
                                                          ? FontWeight.w900
                                                          : FontWeight.w600,
                                                      color: selected
                                                          ? pal.primaryAccent
                                                          : pal.textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                      const Divider(height: 20),
                                      SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          'Notify on every single stop',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: pal.textPrimary,
                                          ),
                                        ),
                                        subtitle: Text(
                                          'Ping me each time a station is cleared along the line',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: pal.textSecondary,
                                          ),
                                        ),
                                        value: rules.notifyEveryStop,
                                        activeColor: pal.primaryAccent,
                                        onChanged: (val) {
                                          appState.updateNotificationRules(
                                            rules.copyWith(
                                              notifyEveryStop: val,
                                            ),
                                          );
                                        },
                                      ),
                                      SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          'Headphone-only alarm & voice',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: pal.textPrimary,
                                          ),
                                        ),
                                        subtitle: Text(
                                          'Push alarms & voices strictly to headphones and pause current media (never speakers)',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: pal.textSecondary,
                                          ),
                                        ),
                                        value: rules.headphoneAudioBypass,
                                        activeColor: pal.primaryAccent,
                                        onChanged: (val) {
                                          appState.updateNotificationRules(
                                            rules.copyWith(
                                              headphoneAudioBypass: val,
                                            ),
                                          );
                                        },
                                      ),
                                      SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          'Voice announcements (1m & Track)',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: pal.textPrimary,
                                          ),
                                        ),
                                        subtitle: Text(
                                          'Narrate track boarding & 1-min approaching alert in a Japanese female voice',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: pal.textSecondary,
                                          ),
                                        ),
                                        value: rules.voiceAnnouncementsEnabled,
                                        activeColor: pal.primaryAccent,
                                        onChanged: (val) {
                                          appState.updateNotificationRules(
                                            rules.copyWith(
                                              voiceAnnouncementsEnabled: val,
                                            ),
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Arrival alarm length',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: pal.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            '${rules.arrivalAlarmDurationSeconds}s',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w900,
                                              color: pal.urgentColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children:
                                            [10, 15, 30, 45, 60].map((secs) {
                                          final selected = rules
                                                  .arrivalAlarmDurationSeconds ==
                                              secs;
                                          return ChoiceChip(
                                            label: Text(
                                              '${secs}s',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: selected
                                                    ? FontWeight.w900
                                                    : FontWeight.w600,
                                                color: selected
                                                    ? const Color(0xFF0F172A)
                                                    : pal.textPrimary,
                                              ),
                                            ),
                                            selected: selected,
                                            selectedColor: pal.primaryAccent,
                                            backgroundColor: pal.scaffoldBg,
                                            onSelected: (_) {
                                              appState.updateNotificationRules(
                                                rules.copyWith(
                                                  arrivalAlarmDurationSeconds:
                                                      secs,
                                                ),
                                              );
                                            },
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              crossFadeState: _notifZippyExpanded
                                  ? CrossFadeState.showSecond
                                  : CrossFadeState.showFirst,
                              duration: const Duration(milliseconds: 220),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Complete / Exit Ride Button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await appState.completeOrCancelRide(
                              saveToHistory: true,
                            );
                            if (context.mounted) {
                              Navigator.of(context).maybePop();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: rem == 0
                                ? pal.successColor
                                : pal.urgentColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          icon: Icon(
                            rem == 0
                                ? Icons.check_circle_rounded
                                : Icons.exit_to_app_rounded,
                          ),
                          label: Text(
                            rem == 0
                                ? 'Complete Commute (Arrived at ${appState.destinationStation.shortName}!)'
                                : 'End Ride / Exit Train',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Focused Pop-Up Arrival Alarm Modal Overlay (with cute train animation & center Dismiss button)
              if (appState.isArrivalAlarmShowing)
                Positioned.fill(
                  child: _ArrivalAlarmFocusOverlay(
                    palette: pal,
                    trainId: trip.trainId,
                    destinationName: appState.destinationStation.shortName,
                    destinationCode: appState.destinationStation.code,
                    track: trip.track,
                    onDismiss: () {
                      appState.dismissArrivalAlarm(completeRide: false);
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ArrivalAlarmFocusOverlay extends StatefulWidget {
  final AnimeThemePalette palette;
  final String trainId;
  final String destinationName;
  final String destinationCode;
  final String? track;
  final VoidCallback onDismiss;

  const _ArrivalAlarmFocusOverlay({
    required this.palette,
    required this.trainId,
    required this.destinationName,
    required this.destinationCode,
    required this.track,
    required this.onDismiss,
  });

  @override
  State<_ArrivalAlarmFocusOverlay> createState() =>
      _ArrivalAlarmFocusOverlayState();
}

class _ArrivalAlarmFocusOverlayState extends State<_ArrivalAlarmFocusOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.palette;
    final isSakura = pal.id == 'sakura';
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Material(
      color: Colors.black.withOpacity(pal.isDark ? 0.84 : 0.72),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(22, 16, 22, 20 + bottomInset),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;
                final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi * 2);

                return Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 380),
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  decoration: BoxDecoration(
                    color: pal.cardBg,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Color.lerp(
                        pal.primaryAccent,
                        pal.urgentColor,
                        0.45 + 0.35 * pulse,
                      )!,
                      width: 2.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: pal.urgentColor.withOpacity(0.28 + 0.16 * pulse),
                        blurRadius: 28,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Top Alarm Pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: pal.urgentColor.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: pal.urgentColor.withOpacity(0.65),
                            width: 1.3,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Transform.rotate(
                              angle: math.sin(t * 2 * math.pi * 6) * 0.22,
                              child: Icon(
                                Icons.alarm_on_rounded,
                                size: 16,
                                color: pal.urgentColor,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                'ARRIVAL ALARM • TRAIN #${widget.trainId}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                  color: pal.urgentColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Headline: You Have Arrived!
                      Text(
                        'You Have Arrived!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          color: pal.textPrimary,
                          letterSpacing: -0.4,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.track != null && widget.track!.isNotEmpty
                            ? '${widget.destinationName} (${widget.destinationCode}) • Track ${widget.track}'
                            : '${widget.destinationName} (${widget.destinationCode})',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: pal.primaryAccent,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Cute Arriving Train Station Diorama Animation
                      Container(
                        width: double.infinity,
                        height: 124,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: pal.primaryAccent.withOpacity(0.45),
                            width: 1.4,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20.5),
                          child: CustomPaint(
                            painter: _CuteArrivedTrainPainter(
                              palette: pal,
                              phase: t,
                              trainId: widget.trainId,
                              stationName: widget.destinationName,
                              isSakura: isSakura,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        isSakura
                            ? '★ Time to step off at ${widget.destinationName}! Check your seat & belongings before heading out~ ♪'
                            : '✦ Pulling into ${widget.destinationName}. Gather your things and head to the doors now!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.8,
                          fontWeight: FontWeight.w600,
                          height: 1.32,
                          color: pal.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Center Prominent Dismiss Alarm Button
                      Center(
                        child: SizedBox(
                          width: 220,
                          height: 52,
                          child: ElevatedButton.icon(
                            key: const Key('arrival_alarm_dismiss_button'),
                            onPressed: widget.onDismiss,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: pal.urgentColor,
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: pal.urgentColor.withOpacity(0.5),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                            icon: const Icon(
                              Icons.alarm_off_rounded,
                              size: 21,
                            ),
                            label: const Text(
                              'DISMISS',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap Dismiss or press any Volume button to silence',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.2,
                          fontWeight: FontWeight.w600,
                          color: pal.textSecondary.withOpacity(0.85),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CuteArrivedTrainPainter extends CustomPainter {
  final AnimeThemePalette palette;
  final double phase;
  final String trainId;
  final String stationName;
  final bool isSakura;

  _CuteArrivedTrainPainter({
    required this.palette,
    required this.phase,
    required this.trainId,
    required this.stationName,
    required this.isSakura,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = palette.isDark;
    final groundY = size.height - 22.0;

    // 1. Soft Night / Pastel Sky
    final skyColors = isSakura
        ? (isDark
            ? [const Color(0xFF1F122B), const Color(0xFF421E4A)]
            : [const Color(0xFFFFE4EE), const Color(0xFFFFF5F8)])
        : (isDark
            ? [const Color(0xFF081021), const Color(0xFF162C4E)]
            : [const Color(0xFFBAE6FD), const Color(0xFFF0F9FF)]);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, groundY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: skyColors,
        ).createShader(Rect.fromLTWH(0, 0, size.width, groundY)),
    );

    // 2. Twinkling celebration sparkles / sakura petals
    for (int i = 0; i < 10; i++) {
      final sx = ((i * 37.0) + 18.0) % (size.width - 16) + 8;
      final sy = ((i * 17.0) + 10.0) % (groundY * 0.55) + 6;
      final tw = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(phase * 2 * math.pi * 2 + i));
      final spColor = (i.isEven ? palette.primaryAccent : const Color(0xFFFDE047))
          .withOpacity(0.75 * tw);
      if (isSakura && i % 2 == 1) {
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(phase * 2 * math.pi + i);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 6.5, height: 3.8),
          Paint()..color = const Color(0xFFF472B6).withOpacity(0.7 * tw),
        );
        canvas.restore();
      } else {
        canvas.drawCircle(Offset(sx, sy), 1.8 * tw + 0.6, Paint()..color = spColor);
      }
    }

    // 3. Cute Station Platform & Japanese Station Signboard on the right
    final platformLeft = size.width * 0.14;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(platformLeft, groundY - 7, size.width - platformLeft, 9),
        const Radius.circular(2),
      ),
      Paint()
        ..color = isDark ? const Color(0xFF334155) : const Color(0xFF94A3B8),
    );
    // Yellow tactile safety line on platform edge
    canvas.drawLine(
      Offset(platformLeft + 2, groundY - 6),
      Offset(size.width - 4, groundY - 6),
      Paint()
        ..color = const Color(0xFFFACC15)
        ..strokeWidth = 1.8,
    );

    // Station Name Signboard Arch on right side of platform
    final signX = size.width - 88.0;
    final signTop = groundY - 64.0;
    const signW = 76.0;
    const signH = 24.0;
    final postPaint = Paint()
      ..color = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)
      ..strokeWidth = 2.6;
    canvas.drawLine(
      Offset(signX + 10, signTop + signH),
      Offset(signX + 10, groundY - 7),
      postPaint,
    );
    canvas.drawLine(
      Offset(signX + signW - 10, signTop + signH),
      Offset(signX + signW - 10, groundY - 7),
      postPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(signX, signTop, signW, signH),
        const Radius.circular(6),
      ),
      Paint()..color = isDark ? const Color(0xFF0F172A) : Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(signX, signTop, signW, signH),
        const Radius.circular(6),
      ),
      Paint()
        ..color = palette.primaryAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    // Top stripe on station sign
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(signX + 3, signTop + 3, signW - 6, 4.5),
        const Radius.circular(2),
      ),
      Paint()..color = palette.primaryAccent,
    );

    final stationLabel = stationName.length > 10
        ? '${stationName.substring(0, 9)}…'
        : stationName;
    final signTp = TextPainter(
      text: TextSpan(
        text: stationLabel.toUpperCase(),
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          color: isDark ? Colors.white : const Color(0xFF0F172A),
          letterSpacing: 0.3,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    signTp.paint(
      canvas,
      Offset(
        signX + (signW - signTp.width) * 0.5,
        signTop + 10.5,
      ),
    );

    // 4. Track Bed & Steel Rail
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, size.width, size.height - groundY),
      Paint()
        ..color = isDark ? const Color(0xFF0B1120) : const Color(0xFFCBD5E1),
    );
    canvas.drawLine(
      Offset(0, groundY + 1.5),
      Offset(size.width, groundY + 1.5),
      Paint()
        ..color = palette.primaryAccent
        ..strokeWidth = 2.4,
    );

    // 5. Cute Chibi Anime Train gently bouncing at the platform with happy face on front!
    final bounce = math.sin(phase * 2 * math.pi * 2) * 1.8;
    const carW = 142.0;
    const carH = 38.0;
    final carLeft = 18.0 + math.sin(phase * 2 * math.pi) * 3.5;
    final carTop = groundY - carH - 4.0 + bounce;

    // Pantograph on roof
    final pantoX = carLeft + 36.0;
    final pantoPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final pantoPath = Path()
      ..moveTo(pantoX - 6, carTop)
      ..lineTo(pantoX, carTop - 8)
      ..lineTo(pantoX + 6, carTop - 14)
      ..moveTo(pantoX - 4, carTop - 14)
      ..lineTo(pantoX + 10, carTop - 14);
    canvas.drawPath(pantoPath, pantoPaint);

    // Train body with cute rounded nose
    final bodyRRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(carLeft, carTop, carW, carH),
      topLeft: const Radius.circular(8),
      bottomLeft: const Radius.circular(6),
      topRight: const Radius.circular(16),
      bottomRight: const Radius.circular(8),
    );
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..color = isDark ? const Color(0xFFF1F5F9) : const Color(0xFFFFFFFF),
    );

    // Livery waist stripe
    canvas.save();
    canvas.clipRRect(bodyRRect);
    canvas.drawRect(
      Rect.fromLTWH(carLeft, carTop, carW, 5),
      Paint()..color = const Color(0xFF334155),
    );
    canvas.drawRect(
      Rect.fromLTWH(carLeft, carTop + carH - 12, carW, 5.5),
      Paint()..color = palette.primaryAccent,
    );
    canvas.drawRect(
      Rect.fromLTWH(carLeft, carTop + carH - 6.5, carW, 2.5),
      Paint()..color = palette.secondaryAccent,
    );

    // Warm glowing passenger windows & open sliding door in middle
    final winColor = isDark
        ? (isSakura ? const Color(0xFFFEF08A) : const Color(0xFFBAE6FD))
        : const Color(0xFF38BDF8).withOpacity(0.75);
    for (int w = 0; w < 3; w++) {
      final wx = carLeft + 10.0 + w * 26.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(wx, carTop + 8.5, 18.0, 12.0),
          const Radius.circular(3),
        ),
        Paint()..color = winColor,
      );
    }

    // Cute happy anime face on the front cab of the train (^ ‿ ^)
    final faceCenterX = carLeft + carW - 22.0;
    final faceCenterY = carTop + 16.0;
    final eyePaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    // Left happy arc eye ^
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(faceCenterX - 7, faceCenterY),
        width: 6,
        height: 5,
      ),
      math.pi,
      math.pi,
      false,
      eyePaint,
    );
    // Right happy arc eye ^
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(faceCenterX + 7, faceCenterY),
        width: 6,
        height: 5,
      ),
      math.pi,
      math.pi,
      false,
      eyePaint,
    );
    // Rosy cheeks on train front
    final cheekPaint = Paint()
      ..color = const Color(0xFFFB7185).withOpacity(0.65);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(faceCenterX - 10, faceCenterY + 4),
        width: 5.5,
        height: 3.2,
      ),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(faceCenterX + 10, faceCenterY + 4),
        width: 5.5,
        height: 3.2,
      ),
      cheekPaint,
    );
    // Happy smile
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(faceCenterX, faceCenterY + 3.5),
        width: 6.5,
        height: 4.5,
      ),
      0,
      math.pi,
      false,
      eyePaint,
    );

    // Train ID badge
    final idTp = TextPainter(
      text: TextSpan(
        text: '#$trainId',
        style: const TextStyle(
          fontSize: 8.0,
          fontWeight: FontWeight.w900,
          color: Color(0xFF0F172A),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    idTp.paint(canvas, Offset(carLeft + 10, carTop + carH - 11.5));

    canvas.restore();

    // Car border
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..color = const Color(0xFF475569).withOpacity(0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Wheels
    final wheelY = carTop + carH + 2.0;
    for (final wx in [
      carLeft + 18,
      carLeft + 32,
      carLeft + carW - 36,
      carLeft + carW - 22,
    ]) {
      canvas.drawCircle(
        Offset(wx, wheelY),
        4.0,
        Paint()..color = const Color(0xFF1E293B),
      );
      canvas.drawCircle(
        Offset(wx, wheelY),
        1.7,
        Paint()..color = const Color(0xFF94A3B8),
      );
    }

    // Little musical note / celebration heart floating above train cab
    final noteY = carTop - 10.0 - math.sin(phase * 2 * math.pi * 2) * 3.0;
    final noteTp = TextPainter(
      text: TextSpan(
        text: isSakura ? '♪ ★' : '✦ ♪',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: palette.primaryAccent,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    noteTp.paint(canvas, Offset(carLeft + carW - 28, noteY));
  }

  @override
  bool shouldRepaint(covariant _CuteArrivedTrainPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.isSakura != isSakura;
}
