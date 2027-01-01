import 'package:my_portfolio/app/router/app_routes.dart';

/// The games in the phone's Games folder, in the order they are shown.
enum PhoneGame {
  bunk('Bunk', AppRoutes.bunk);

  const PhoneGame(this.label, this.route);

  final String label;
  final String route;
}
