import 'package:my_portfolio/app/router/app_routes.dart';

/// What the phone's home screen holds, in reading order.
enum HomeTile {
  work('Work', route: AppRoutes.work),
  about('About', route: AppRoutes.about),
  writing('Writing', route: AppRoutes.blog),
  contact('Contact'),
  games('Games');

  const HomeTile(this.label, {this.route});

  final String label;

  /// The page a tile leaves for. A tile without one opens inside the phone.
  final String? route;
}
