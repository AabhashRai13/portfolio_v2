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
    shortestRest: 3,
    longestRest: 6,
    scanArc: 1,
    scanSpeed: 0.8,
    turnPerSecond: 2.4,
    lookAroundSeconds: 6,
    hidingPlacesChecked: 2,
    listenSeconds: 4,
    checksOnAHunch: true,
    stoops: false,
    ballsBelieved: 1,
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
    shortestRest: 0.8,
    longestRest: 1.6,
    lookAroundSeconds: 2.5,
    listenSeconds: 2,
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
    shortestRest: 2,
    longestRest: 4,
    scanArc: 0.3,
    turnPerSecond: 2.2,
    lookAroundSeconds: 2.5,
    hidingPlacesChecked: 0,
    reelSeconds: 0.9,
    ballsBelieved: 1000,
  ),
  slink(
    fullName: 'Slink',
    weapon: Weapon.slingshot,
    sightRange: 15,
    watchfulness: 1.2,
    strollSpeed: 1.8,
    searchSpeed: 2.8,
    chaseSpeed: 3.7,
    shortestRest: 4,
    longestRest: 7,
    scanArc: 1.2,
    scanSpeed: 0.7,
    turnPerSecond: 4.5,
    lookAroundSeconds: 7,
    hidingPlacesChecked: 0,
    fetchesFromHiding: false,
    watchesFromAfar: true,
    keepsBack: 3.5,
    ballsBelieved: 1,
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
    shortestRest: 0.6,
    longestRest: 1.4,
    scanArc: 0.9,
    scanSpeed: 2.6,
    turnPerSecond: 4,
    listenSeconds: 1.5,
    reelSeconds: 2.5,
    needsCompany: true,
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
    this.shortestRest = 1.2,
    this.longestRest = 3,
    this.scanArc = 0.64,
    this.scanSpeed = 1.4,
    this.turnPerSecond = 3.5,
    this.lookAroundSeconds = 4,
    this.hidingPlacesChecked = 1,
    this.listenSeconds = 3,
    this.checksOnAHunch = false,
    this.stoops = true,
    this.fetchesFromHiding = true,
    this.watchesFromAfar = false,
    this.keepsBack = 0,
    this.reelSeconds = 1.5,
    this.needsCompany = false,
    this.ballsBelieved = 2,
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

  /// How long he stands at each stop of his round, in seconds.
  final double shortestRest;
  final double longestRest;

  /// Radians to either side that he looks about while he stands, and how
  /// quickly he does it.
  final double scanArc;
  final double scanSpeed;

  /// In radians. One who turns slowly is easily got behind.
  final double turnPerSecond;

  /// Seconds that he looks about where he lost Rice before he leaves off.
  final double lookAroundSeconds;

  /// How many hiding places he looks into before he goes back to his day.
  final int hidingPlacesChecked;

  /// Seconds for which he puts his ear to each of them.
  final double listenSeconds;

  /// Whether a noise alone sends him to the hiding places.
  final bool checksOnAHunch;

  /// Whether he bends down to look under the furniture.
  final bool stoops;

  /// Whether he fetches Rice out of a hiding place that he saw him get into.
  /// One who does not stands in front of it instead.
  final bool fetchesFromHiding;

  /// Whether he turns to a noise far off and watches, where the others walk
  /// over.
  final bool watchesFromAfar;

  /// How many cells he keeps between himself and whoever he shoots at.
  final double keepsBack;

  /// Seconds that a shove leaves him staggering.
  final double reelSeconds;

  /// Whether a shove sends him off to fetch another of his own, when none of
  /// them is near.
  final bool needsCompany;

  /// How many balls he goes to look at before he wonders who throws them, and
  /// goes to look there instead.
  final int ballsBelieved;

  /// The staff send the boys from St Aldric's packing.
  bool get scoldsTrespassers => isStaff;
}
