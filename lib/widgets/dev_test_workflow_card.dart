import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../models/dev_test_stage.dart';
import '../providers/app_state.dart';
import '../views/active_ride_screen.dart';

class DevTestWorkflowCard extends StatefulWidget {
  final bool isActiveRideContext;

  const DevTestWorkflowCard({
    super.key,
    required this.isActiveRideContext,
  });

  @override
  State<DevTestWorkflowCard> createState() => _DevTestWorkflowCardState();
}

class _DevTestWorkflowCardState extends State<DevTestWorkflowCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppState>().refreshDevHeadphoneStatus();
    });
  }

  void _openActiveRide() {
    final nav = appNavigatorKey.currentState;
    if (nav == null) return;
    if (!activeRideRouteObserver.isActiveRideInStack) {
      nav.popUntil((r) => r.isFirst);
      nav.push(ActiveRideScreen.route());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        final pal = appState.palette;
        final rules = appState.notificationRules;
        final currentStage = appState.devWorkflowStage;
        final autoRunning = appState.devWorkflowAutoRunning;
        final paused = appState.devWorkflowPaused;
        final completed = appState.devWorkflowCompleted;
        final waitingDismiss = appState.devWorkflowWaitingForDismiss;
        final headphonesOn = appState.devHeadphonesConnected;

        final stageBadgeText = completed
            ? 'DONE'
            : (currentStage != null ? '$currentStage/5' : 'READY');
        final stageBadgeColor = completed
            ? pal.successColor
            : (waitingDismiss
                ? pal.urgentColor
                : (currentStage != null
                    ? pal.primaryAccent
                    : pal.secondaryAccent));

        final hpColor = headphonesOn == true
            ? pal.successColor
            : (headphonesOn == false
                ? const Color(0xFFF59E0B)
                : pal.textSecondary);
        final hpLabel = headphonesOn == true
            ? 'Headphones'
            : (headphonesOn == false ? 'No Headset' : 'Audio');

        final statusText = appState.devWorkflowStatusMessage.isNotEmpty
            ? appState.devWorkflowStatusMessage
            : 'Run Auto (0 → 5) or tap any stage button to test a feature.';

        final showReset = currentStage != null ||
            appState.isDevTestRide ||
            completed ||
            waitingDismiss;

        final List<String> disabledAudioNotes = [];
        if (!rules.headphoneAudioBypass) {
          disabledAudioNotes.add('Headphone push-through is OFF');
        }
        if (!rules.voiceAnnouncementsEnabled) {
          disabledAudioNotes.add('Voice announcements are OFF');
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: pal.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: autoRunning || waitingDismiss
                  ? pal.secondaryAccent.withOpacity(0.85)
                  : pal.cardBorder,
              width: autoRunning || waitingDismiss ? 1.5 : 1.1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Title + Stage Badge + Tappable Headphone Chip
              Row(
                children: [
                  Icon(
                    Icons.science_rounded,
                    size: 17,
                    color: pal.secondaryAccent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Feature Test Suite',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: pal.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: stageBadgeColor.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: stageBadgeColor.withOpacity(0.55),
                      ),
                    ),
                    child: Text(
                      stageBadgeText,
                      style: TextStyle(
                        fontSize: 10.2,
                        fontWeight: FontWeight.w900,
                        color: stageBadgeColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => appState.refreshDevHeadphoneStatus(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: hpColor.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: hpColor.withOpacity(0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            headphonesOn == true
                                ? Icons.headphones_rounded
                                : Icons.headset_off_rounded,
                            size: 12,
                            color: hpColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            hpLabel,
                            style: TextStyle(
                              fontSize: 10.0,
                              fontWeight: FontWeight.w800,
                              color: hpColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Primary Workflow Controls Row
              if (!autoRunning && !waitingDismiss)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        key: const Key('dev_workflow_auto_run_button'),
                        onPressed: () {
                          appState.startDevWorkflow(
                            autoPlay: true,
                            startStage: 0,
                            onOpenActiveRide: _openActiveRide,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: pal.secondaryAccent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text(
                          'Run Auto (0 → 5)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    if (showReset) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        key: const Key('dev_workflow_reset_button'),
                        onPressed: () async {
                          final wasRidingDev = appState.isDevTestRide;
                          await appState.resetDevWorkflow(exitDevRide: true);
                          if (wasRidingDev &&
                              widget.isActiveRideContext &&
                              context.mounted) {
                            Navigator.of(context).maybePop();
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.restart_alt_rounded, size: 17),
                        label: const Text(
                          'Reset',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                )
              else if (autoRunning)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => appState.togglePauseDevWorkflow(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: paused
                              ? pal.primaryAccent
                              : const Color(0xFFF59E0B),
                          foregroundColor: const Color(0xFF0F172A),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          paused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          size: 17,
                        ),
                        label: Text(
                          paused ? 'Resume' : 'Pause',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => appState.nextDevWorkflowStage(
                        onOpenActiveRide: _openActiveRide,
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.skip_next_rounded, size: 17),
                      label: const Text(
                        'Next',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton(
                      onPressed: () async {
                        final wasRidingDev = appState.isDevTestRide;
                        await appState.resetDevWorkflow(exitDevRide: true);
                        if (wasRidingDev &&
                            widget.isActiveRideContext &&
                            context.mounted) {
                          Navigator.of(context).maybePop();
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: pal.urgentColor,
                        side: BorderSide(
                          color: pal.urgentColor.withOpacity(0.55),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Stop',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: pal.urgentColor.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: pal.urgentColor.withOpacity(0.6),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.volume_down_rounded,
                              size: 16,
                              color: pal.urgentColor,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Press Volume or DISMISS',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: pal.urgentColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      key: const Key('dev_workflow_reset_button'),
                      onPressed: () async {
                        final wasRidingDev = appState.isDevTestRide;
                        await appState.resetDevWorkflow(exitDevRide: true);
                        if (wasRidingDev &&
                            widget.isActiveRideContext &&
                            context.mounted) {
                          Navigator.of(context).maybePop();
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.restart_alt_rounded, size: 17),
                      label: const Text(
                        'Reset',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 10),

              // 6 Stage Quick-Trigger Pills (0 -> 5)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: kDevTestStages.map((stage) {
                  final i = stage.index;
                  final isCurrent = currentStage == i && !completed;
                  final isDone =
                      completed || (currentStage != null && i < currentStage);
                  final label = i == 5
                      ? '5 • ${rules.arrivalAlarmDurationSeconds}s Alarm'
                      : stage.shortLabel;
                  final borderColor = isCurrent
                      ? pal.primaryAccent
                      : (isDone
                          ? pal.successColor.withOpacity(0.6)
                          : pal.cardBorder);
                  final bgColor = isCurrent
                      ? pal.primaryAccent.withOpacity(0.20)
                      : (isDone
                          ? pal.successColor.withOpacity(0.12)
                          : pal.scaffoldBg.withOpacity(0.65));
                  final textColor = isCurrent
                      ? pal.primaryAccent
                      : (isDone ? pal.successColor : pal.textSecondary);

                  return InkWell(
                    key: Key('dev_stage_btn_$i'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      appState.runDevWorkflowStage(
                        i,
                        continueAuto: false,
                        onOpenActiveRide: _openActiveRide,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: borderColor,
                          width: isCurrent ? 1.5 : 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isDone) ...[
                            Icon(
                              Icons.check_circle_rounded,
                              size: 12.5,
                              color: pal.successColor,
                            ),
                            const SizedBox(width: 4),
                          ] else if (isCurrent) ...[
                            Icon(
                              Icons.bolt_rounded,
                              size: 12.5,
                              color: pal.primaryAccent,
                            ),
                            const SizedBox(width: 3),
                          ],
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 11.2,
                              fontWeight: isCurrent || isDone
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 10),

              // Status Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: pal.scaffoldBg.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.cardBorder.withOpacity(0.8)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: completed ? pal.successColor : pal.textPrimary,
                      ),
                    ),
                    if (disabledAudioNotes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Note: ${disabledAudioNotes.join(' • ')} in Settings.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.8,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Ride Step Controls (only shown while riding)
              if (appState.isRiding) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('dev_ride_next_stop_button'),
                        onPressed: appState.stopsRemaining > 0
                            ? () => appState.simulateNextStop()
                            : null,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        icon: const Icon(Icons.skip_next_rounded, size: 17),
                        label: const Text(
                          '+1 Stop',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('dev_ride_clean_exit_button'),
                        onPressed: () async {
                          await appState.resetDevWorkflow(exitDevRide: true);
                          if (appState.isRiding) {
                            await appState.completeOrCancelRide(
                              saveToHistory: false,
                            );
                          }
                          if (widget.isActiveRideContext && context.mounted) {
                            Navigator.of(context).maybePop();
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: pal.urgentColor,
                          side: BorderSide(
                            color: pal.urgentColor.withOpacity(0.55),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        icon: const Icon(Icons.cleaning_services_rounded, size: 15),
                        label: const Text(
                          'Clean Exit',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
