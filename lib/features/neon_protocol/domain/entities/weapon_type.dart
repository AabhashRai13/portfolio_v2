enum WeaponType {
  pulseBlaster(
    label: 'Pulse Blaster',
    damage: 20,
    interval: 0.28,
    clipSize: 12,
    startReserve: null,
    maxReserve: null,
    reloadSeconds: 1.1,
    range: 24,
    spread: 0.01,
  ),
  arcRepeater(
    label: 'Arc Repeater',
    damage: 9,
    interval: 0.09,
    clipSize: 40,
    startReserve: 120,
    maxReserve: 240,
    reloadSeconds: 1.6,
    range: 18,
    spread: 0.045,
  ),
  railLance(
    label: 'Rail Lance',
    damage: 90,
    interval: 1,
    clipSize: 4,
    startReserve: 8,
    maxReserve: 20,
    reloadSeconds: 2,
    range: 24,
    spread: 0,
  );

  const WeaponType({
    required this.label,
    required this.damage,
    required this.interval,
    required this.clipSize,
    required this.startReserve,
    required this.maxReserve,
    required this.reloadSeconds,
    required this.range,
    required this.spread,
  });

  final String label;
  final double damage;
  final double interval;
  final int clipSize;
  final int? startReserve;
  final int? maxReserve;
  final double reloadSeconds;
  final double range;
  final double spread;
}
