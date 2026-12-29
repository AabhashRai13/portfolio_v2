import 'package:my_portfolio/app/router/app_routes.dart';

/// The site's sections, in display order. Each is an HTML page served beside
/// the app, so opening one leaves it.
enum SiteSection {
  work('Work', AppRoutes.work),
  about('About', AppRoutes.about),
  writing('Writing', AppRoutes.blog),
  contact('Contact', AppRoutes.contact);

  const SiteSection(this.label, this.route);

  final String label;
  final String route;
}
