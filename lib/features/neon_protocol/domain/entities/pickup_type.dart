enum PickupType {
  radio,
  keys,
  phone,
  frontDoorKey,
  boltCutters,
  ball,
  marbles,
  duster;

  /// What he uses up on the hunters, where the rest is what he came for.
  bool get isForThePocket => this == ball || this == marbles || this == duster;
}
