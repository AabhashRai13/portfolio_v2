import 'dart:math' as math;

/// The five people looking for Rice, and how each of them goes about it.
enum HunterProfile {
  grimsby(
    fullName: 'Dr Grimsby',
    isStaff: true,
    sightRange: 9,
    sightHalfAngle: 1.3,
    watchfulness: 1.3,
    hearing: 1.5,
    strollSpeed: 0.9,
    searchSpeed: 1.4,
    walksWithCane: true,
  ),
  stroud(
    fullName: 'Mr Stroud',
    isStaff: true,
    sightRange: 9,
    strollSpeed: 1.7,
    searchSpeed: 2.9,
    callsTheOthers: true,
  ),
  moose(
    fullName: 'Moose',
    sightRange: 6,
    watchfulness: 0.8,
    hearing: 0.8,
    strollSpeed: 1.2,
    searchSpeed: 3.4,
  ),
  slink(
    fullName: 'Slink',
    sightRange: 15,
    watchfulness: 1.2,
    strollSpeed: 1.8,
    searchSpeed: 2.8,
  ),
  stub(
    fullName: 'Stub',
    sightRange: 7,
    hearing: 1.2,
    strollSpeed: 1.6,
    searchSpeed: 2.6,
    callsTheOthers: true,
  );

  const HunterProfile({
    required this.fullName,
    required this.sightRange,
    required this.strollSpeed,
    required this.searchSpeed,
    this.isStaff = false,
    this.sightHalfAngle = math.pi / 3.4,
    this.watchfulness = 1,
    this.hearing = 1,
    this.callsTheOthers = false,
    this.walksWithCane = false,
  });

  final String fullName;

  /// The staff hand out detention, the rivals a beating.
  final bool isStaff;

  /// How many cells away he can make somebody out.
  final double sightRange;

  /// Radians to either side of where he faces.
  final double sightHalfAngle;

  /// How quickly he recognises Rice, where 1 is normal.
  final double watchfulness;

  /// How much further than normal a noise reaches him.
  final double hearing;

  /// In cells per second.
  final double strollSpeed;
  final double searchSpeed;

  /// With a whistle or a shout, once he is sure of what he sees.
  final bool callsTheOthers;

  /// Which is heard before he is seen.
  final bool walksWithCane;
}
