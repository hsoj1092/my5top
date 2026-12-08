class DevTestStageInfo {
  final int index;
  final String shortLabel;
  final String title;
  final String description;
  final Duration? autoHoldDuration; // null means wait for user action (e.g. alarm dismiss)

  const DevTestStageInfo({
    required this.index,
    required this.shortLabel,
    required this.title,
    required this.description,
    this.autoHoldDuration,
  });
}

const List<DevTestStageInfo> kDevTestStages = [
  DevTestStageInfo(
    index: 0,
    shortLabel: '0 • Audio',
    title: 'Headphone & Audio Check',
    description: 'Verifies headphone connection & prepares a clean test commute',
    autoHoldDuration: Duration(milliseconds: 2500),
  ),
  DevTestStageInfo(
    index: 1,
    shortLabel: '1 • Track 8',
    title: 'Track Drop + Voice',
    description: 'Posts Track 8 & narrates "Train is boarding on track 8"',
    autoHoldDuration: Duration(milliseconds: 5000),
  ),
  DevTestStageInfo(
    index: 2,
    shortLabel: '2 • Board',
    title: 'Board & Live Ride',
    description: 'Boards test train & focuses live stop timeline',
    autoHoldDuration: Duration(milliseconds: 3500),
  ),
  DevTestStageInfo(
    index: 3,
    shortLabel: '3 • Stops',
    title: 'Stop Countdown Alert',
    description: 'Advances to X stops away & fires countdown alert',
    autoHoldDuration: Duration(milliseconds: 4000),
  ),
  DevTestStageInfo(
    index: 4,
    shortLabel: '4 • 1m Voice',
    title: '1-Min Alert + JP Voice',
    description:
        'Triggers 1-min alert & speaks "The train will be arriving shortly"',
    autoHoldDuration: Duration(milliseconds: 5500),
  ),
  DevTestStageInfo(
    index: 5,
    shortLabel: '5 • Alarm',
    title: 'Arrival Alarm + Dismiss',
    description: 'Rings looping headphone alarm & modal — press Volume or DISMISS',
    autoHoldDuration: null,
  ),
];
