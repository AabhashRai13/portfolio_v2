class PlayerIntent {
  double forward = 0;
  double strafe = 0;
  double turn = 0;
  bool sprint = false;
  bool fire = false;
  bool reload = false;
  bool interact = false;
  int? weaponSlot;

  void clearOneShots() {
    turn = 0;
    reload = false;
    interact = false;
    weaponSlot = null;
  }

  void clear() {
    clearOneShots();
    forward = 0;
    strafe = 0;
    sprint = false;
    fire = false;
  }
}
