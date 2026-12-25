import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon.dart';

/// The five people looking for Rice, and how each of them goes about it.
enum HunterProfile {
  grimsby(
    fullName: 'Dr Grimsby',
    isStaff: true,
    punishment: Punishment.expulsion,
    sightRange: 9,
    sightHalfAngle: 1.3,
    watchfulness: 1.3,
    hearing: 1.5,
    strollSpeed: 0.9,
    searchSpeed: 1.4,
    chaseSpeed: 2.2,
    patrolRange: 5,
  ),
  stroud(
    fullName: 'Mr Stroud',
    isStaff: true,
    punishment: Punishment.detention,
    sightRange: 9,
    strollSpeed: 1.7,
    searchSpeed: 2.9,
    chaseSpeed: 3.9,
    callsTheOthers: true,
  ),
  moose(
    fullName: 'Moose',
    weapon: Weapon.cricketBat,
    sightRange: 6,
    watchfulness: 0.8,
    hearing: 0.8,
    strollSpeed: 1.2,
    searchSpeed: 3.4,
    chaseSpeed: 4.1,
  ),
  slink(
    fullName: 'Slink',
    weapon: Weapon.slingshot,
    sightRange: 15,
    watchfulness: 1.2,
    strollSpeed: 1.8,
    searchSpeed: 2.8,
    chaseSpeed: 3.7,
  ),
  stub(
    fullName: 'Stub',
    weapon: Weapon.belt,
    sightRange: 7,
    hearing: 1.2,
    strollSpeed: 1.6,
    searchSpeed: 2.6,
    chaseSpeed: 3.5,
    callsTheOthers: true,
  );

  const HunterProfile({
    required this.fullName,
    required this.sightRange,
    required this.strollSpeed,
    required this.searchSpeed,
    required this.chaseSpeed,
    this.patrolRange = 11,
    this.isStaff = false,
    this.weapon,
    this.punishment = Punishment.beating,
    this.sightHalfAngle = math.pi / 3.4,
    this.watchfulness = 1,
    this.hearing = 1,
    this.callsTheOthers = false,
  });

  final String fullName;

  final bool isStaff;

  /// What a rival hits with. The staff have no need of one.
  final Weapon? weapon;

  /// What he does to a player he gets hold of.
  final Punishment punishment;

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

  /// Rice runs at 4.4, so nobody keeps up with him for long.
  final double chaseSpeed;

  /// How many cells from where he starts his patrol takes him.
  final int patrolRange;

  /// With a whistle or a shout, when he first comes over to look at Rice.
  final bool callsTheOthers;
}
