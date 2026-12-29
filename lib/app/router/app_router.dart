import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/analytics/analytics_route_observer.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/app/router/app_routes.dart';
import 'package:my_portfolio/core/presentation/widgets/app_theme_scope.dart';
import 'package:my_portfolio/core/services/site_analytics_service.dart';
import 'package:my_portfolio/features/about/presentation/views/about_page.dart';
import 'package:my_portfolio/features/blog_detail/presentation/controllers/blog_post_detail_controller.dart';
import 'package:my_portfolio/features/blog_detail/presentation/views/blog_post_detail_page.dart';
import 'package:my_portfolio/features/blog_list/presentation/controllers/blog_list_controller.dart';
import 'package:my_portfolio/features/blog_list/presentation/views/blog_list_page.dart';
import 'package:my_portfolio/features/landing/presentation/views/contact_landing_page.dart';
import 'package:my_portfolio/features/landing/presentation/views/landing_page.dart';
import 'package:my_portfolio/features/marriage/data/guest_store.dart';
import 'package:my_portfolio/features/marriage/domain/repositories/marriage_table_repository.dart';
import 'package:my_portfolio/features/marriage/presentation/controllers/marriage_table_controller.dart';
import 'package:my_portfolio/features/marriage/presentation/views/games_page.dart';
import 'package:my_portfolio/features/marriage/presentation/views/marriage_lobby_page.dart';
import 'package:my_portfolio/features/marriage/presentation/views/marriage_table_page.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_page.dart';
import 'package:my_portfolio/features/newsletter/presentation/controllers/newsletter_controller.dart';
import 'package:my_portfolio/features/newsletter/presentation/views/newsletter_page.dart';
import 'package:my_portfolio/features/projects/presentation/controllers/work_controller.dart';
import 'package:my_portfolio/features/projects/presentation/views/all_projects_page.dart';
import 'package:my_portfolio/features/projects/presentation/views/work_page.dart';

class AppRouter {
  static final GoRouter router = createRouter(
    observers: [AnalyticsRouteObserver(getIt<SiteAnalyticsService>())],
  );

  static GoRouter createRouter({
    String initialLocation = AppRoutes.home,
    List<NavigatorObserver> observers = const <NavigatorObserver>[],
  }) {
    // Pages are pushed so the landing stays alive underneath, but the address
    // bar must still show the open page. Every pushed route is a top-level,
    // deep-linkable path, so reflecting it is safe.
    GoRouter.optionURLReflectsImperativeAPIs = true;
    return GoRouter(
      initialLocation: initialLocation,
      observers: observers,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          pageBuilder: (context, state) => _sitePage(
            state,
            const AppThemeScope(child: LandingPage()),
          ),
        ),
        GoRoute(
          path: AppRoutes.work,
          pageBuilder: (context, state) => _sitePage(
            state,
            AppThemeScope(
              child: WorkPage(controller: getIt.get<WorkController>()),
            ),
          ),
          routes: [
            GoRoute(
              path: AppRoutes.allWorkSegment,
              pageBuilder: (context, state) => _sitePage(
                state,
                AppThemeScope(
                  child: AllProjectsPage(
                    controller: getIt.get<WorkController>(),
                  ),
                ),
              ),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.game,
          pageBuilder: (context, state) => _sitePage(
            state,
            const AppThemeScope(child: GamesPage()),
          ),
        ),
        GoRoute(
          path: AppRoutes.marriage,
          pageBuilder: (context, state) => _sitePage(
            state,
            AppThemeScope(
              child: MarriageLobbyPage(
                repository: getIt.get<MarriageTableRepository>(),
                guest: getIt.get<GuestStore>(),
              ),
            ),
          ),
          routes: [
            GoRoute(
              path: AppRoutes.marriageTableSegment,
              pageBuilder: (context, state) => _sitePage(
                state,
                AppThemeScope(
                  child: MarriageTablePage(
                    tableId: state.pathParameters['tableId']!,
                    controllerFor: (tableId) =>
                        getIt.get<MarriageTableController>(param1: tableId),
                  ),
                ),
              ),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.bunk,
          pageBuilder: (context, state) => _sitePage(
            state,
            const AppThemeScope(child: NeonProtocolPage()),
          ),
        ),
        GoRoute(
          path: AppRoutes.about,
          pageBuilder: (context, state) => _sitePage(
            state,
            const AppThemeScope(child: AboutPage()),
          ),
        ),
        GoRoute(
          path: AppRoutes.contact,
          pageBuilder: (context, state) => _sitePage(
            state,
            const AppThemeScope(child: ContactLandingPage()),
          ),
        ),
        GoRoute(
          path: AppRoutes.blog,
          pageBuilder: (context, state) => _sitePage(
            state,
            AppThemeScope(
              child: BlogListPage(
                blogListController: getIt.get<BlogListController>(),
              ),
            ),
          ),
          routes: [
            GoRoute(
              path: AppRoutes.blogDetailSegment,
              pageBuilder: (context, state) => _sitePage(
                state,
                AppThemeScope(
                  child: BlogPostDetailPage(
                    slug: state.pathParameters['slug']!,
                    blogPostDetailController: getIt
                        .get<BlogPostDetailController>(),
                    newsletterController: getIt.get<NewsletterController>(),
                  ),
                ),
              ),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.newsletter,
          pageBuilder: (context, state) => _sitePage(
            state,
            AppThemeScope(
              child: NewsletterPage(
                newsletterController: getIt.get<NewsletterController>(),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.content,
          redirect: (context, state) => AppRoutes.home,
        ),
      ],
    );
  }

  static Page<void> _sitePage(GoRouterState state, Widget child) {
    return NoTransitionPage<void>(
      key: state.pageKey,
      // The matched pattern (e.g. /blog/:slug) keeps screen_view low-cardinality.
      name: state.fullPath ?? state.uri.path,
      child: child,
    );
  }
}
