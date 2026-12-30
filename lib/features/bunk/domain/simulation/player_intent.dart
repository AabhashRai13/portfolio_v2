class PlayerIntent {
  double forward = 0;
  double strafe = 0;
  double turn = 0;

  /// Radians to look further up.
  double lift = 0;
  bool run = false;
  bool creep = false;
  bool crawl = false;
  bool holdBreath = false;
  bool lean = false;
  bool aim = false;
  bool throwBall = false;
  bool spillMarbles = false;
  bool throwDuster = false;
  bool shove = false;
  bool interact = false;

  void clearOneShots() {
    turn = 0;
    lift = 0;
    throwBall = false;
    spillMarbles = false;
    throwDuster = false;
    shove = false;
    interact = false;
    lean = false;
  }

  void clear() {
    clearOneShots();
    forward = 0;
    strafe = 0;
    run = false;
    creep = false;
    crawl = false;
    holdBreath = false;
    aim = false;
  }
}
