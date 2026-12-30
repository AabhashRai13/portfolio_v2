/// What the three from St Aldric's brought with them.
enum Weapon {
  cricketBat(reach: 0.95, windUp: 0.55, rest: 1.3, damage: 45),
  belt(reach: 0.75, windUp: 0.25, rest: 0.7, damage: 20),
  slingshot(reach: 7, windUp: 0.6, rest: 1.5, damage: 15, shoots: true);

  const Weapon({
    required this.reach,
    required this.windUp,
    required this.rest,
    required this.damage,
    this.shoots = false,
  });

  /// In cells.
  final double reach;

  /// Seconds between starting on a blow and landing it.
  final double windUp;

  /// Seconds before the next one.
  final double rest;

  /// Out of the hundred that the player starts with.
  final double damage;

  /// Whether the blow flies there by itself.
  final bool shoots;
}

/// What becomes of a player whom somebody gets hold of.
enum Punishment { beating, detention, expulsion }
