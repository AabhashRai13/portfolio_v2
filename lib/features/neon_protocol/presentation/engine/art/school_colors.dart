import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';

/// The colours of the school and of everything in it.
abstract final class SchoolColors {
  static const white = Color(0xFFFFFFFF);
  static const shadow = Color(0xFF14171A);
  static const outline = Color(0xFF1C1F22);

  static const brick = Color(0xFFA9634B);
  static const brickLight = Color(0xFFBB7559);
  static const brickDark = Color(0xFF8F4F3D);
  static const mortar = Color(0xFFC7AF9B);
  static const stone = Color(0xFFDDD3BF);
  static const stoneShade = Color(0xFFB3A78F);

  static const wallCream = Color(0xFFE6DFCB);
  static const wallSage = Color(0xFF8FA893);
  static const wallSageLight = Color(0xFFA9BEAB);
  static const wallStripe = Color(0xFF56705F);
  static const skirting = Color(0xFF454B47);
  static const cork = Color(0xFFBF9561);
  static const corkShade = Color(0xFFA47C4C);

  static const windowFrame = Color(0xFFF1EEE4);
  static const windowFrameShade = Color(0xFFB9B6AA);
  static const glassFromOutside = Color(0xFF3E5561);
  static const glassReflection = Color(0xFF7C9BA8);
  static const glassFromInside = Color(0xFFDDEBF0);
  static const glassTrees = Color(0xFFA3BFA8);

  static const wood = Color(0xFFB08555);
  static const woodLight = Color(0xFFC79C6A);
  static const woodShade = Color(0xFF8A643D);
  static const woodGap = Color(0xFF4E3723);
  static const timber = Color(0xFF8C7A61);
  static const timberLight = Color(0xFFA3917A);
  static const timberShade = Color(0xFF6B5B46);
  static const roofFelt = Color(0xFF4C5254);

  static const leaf = Color(0xFF55813F);
  static const leafLight = Color(0xFF75A04F);
  static const leafDark = Color(0xFF345730);
  static const leafShadow = Color(0xFF1F3722);

  static const playRed = Color(0xFFD8483E);
  static const playRedShade = Color(0xFFA5322D);
  static const playYellow = Color(0xFFF2C141);
  static const playYellowShade = Color(0xFFCB9A2B);
  static const playBlue = Color(0xFF3B7FC0);
  static const playBlueShade = Color(0xFF285C90);

  static const metal = Color(0xFF9AA3A8);
  static const metalLight = Color(0xFFC6CDD0);
  static const metalDark = Color(0xFF50585D);
  static const railing = Color(0xFF2B3A38);
  static const locker = Color(0xFF4A76A3);
  static const lockerLight = Color(0xFF6B95BF);
  static const lockerShade = Color(0xFF31547A);
  static const door = Color(0xFF3F7C84);
  static const doorLight = Color(0xFF589AA2);
  static const doorShade = Color(0xFF2B5A61);

  static const street = Color(0xFF8B8F90);
  static const pavement = Color(0xFFC9C2B2);
  static const outdoorLight = Color(0xFFE9F3F5);

  static const tarmac = Color(0xFF7F868A);
  static const tarmacLight = Color(0xFF9BA2A5);
  static const tarmacDark = Color(0xFF666D71);
  static const paintWhite = Color(0xFFEDEDE4);
  static const paintYellow = Color(0xFFE9C44E);
  static const lino = Color(0xFFA9ABA0);
  static const linoDark = Color(0xFF97998E);
  static const linoSeam = Color(0xFF7D7F76);
  static const paving = Color(0xFFC2B49C);
  static const pavingWarm = Color(0xFFCDBB9E);
  static const pavingCool = Color(0xFFB3A993);
  static const pavingSeam = Color(0xFF8B7F69);
  static const ceilingTile = Color(0xFFC9CAC2);
  static const ceilingSeam = Color(0xFF8E9089);
  static const lampOff = Color(0xFFA6ABA9);

  static const brass = Color(0xFFD9AE4A);
  static const brassLight = Color(0xFFF5DA8A);
  static const brassShade = Color(0xFF9A7528);
  static const plastic = Color(0xFF3A4045);
  static const plasticLight = Color(0xFF5E676D);
  static const screenLight = Color(0xFFBFE3F2);
  static const ballWhite = Color(0xFFF4F3EC);
  static const ballShade = Color(0xFFBFC3C2);
  static const ballPatch = Color(0xFF2C3136);

  static const signGreen = Color(0xFF1F9D5B);
  static const signGreenLight = Color(0xFF4CCB86);
  static const signUnlit = Color(0xFF6E7573);
  static const signUnlitMark = Color(0xFFA8AEAB);
  static const itemLight = Color(0xFFFFE9AE);

  static const skin = Color(0xFFE0AA82);
  static const skinLight = Color(0xFFF0C29E);
  static const skinShade = Color(0xFFB5805C);
  static const sleeve = Color(0xFFC1472B);
  static const sleeveLight = Color(0xFFD9623F);
  static const sleeveShade = Color(0xFF8E2F1E);

  static SkyColors sky(LevelTheme theme) => switch (theme) {
    LevelTheme.playground || LevelTheme.corridors => const (
      zenith: Color(0xFF86AFD0),
      cloudLight: Color(0xFFF6F9F9),
      cloud: Color(0xFFE4ECEF),
      cloudShade: Color(0xFFC9D6DD),
      farTrees: Color(0xFF9DB8B2),
      nearTrees: Color(0xFF6E9478),
      nearTreesLight: Color(0xFF86A987),
      house: Color(0xFFBFA596),
      roof: Color(0xFF8E8582),
    ),
    LevelTheme.frontYard => const (
      zenith: Color(0xFF9FACD8),
      cloudLight: Color(0xFFFFF6E3),
      cloud: Color(0xFFFBE5C6),
      cloudShade: Color(0xFFEFC9A6),
      farTrees: Color(0xFFC4BD98),
      nearTrees: Color(0xFF93995F),
      nearTreesLight: Color(0xFFB6AF6B),
      house: Color(0xFFD9AE8C),
      roof: Color(0xFFA67A6B),
    ),
  };
}

typedef SkyColors = ({
  Color zenith,
  Color cloudLight,
  Color cloud,
  Color cloudShade,
  Color farTrees,
  Color nearTrees,
  Color nearTreesLight,
  Color house,
  Color roof,
});
