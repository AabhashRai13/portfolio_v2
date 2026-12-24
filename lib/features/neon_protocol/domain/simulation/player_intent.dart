class PlayerIntent {
  double forward = 0;
  double strafe = 0;
  double turn = 0;

  /// Radians to look further up.
  double lift = 0;
  bool run = false;
  bool creep = false;
  bool throwBall = false;
  bool interact = false;

  void clearOneShots() {
    turn = 0;
    lift = 0;
    throwBall = false;
    interact = false;
  }

  void clear() {
    clearOneShots();
    forward = 0;
    strafe = 0;
    run = false;
    creep = false;
  }
}
