import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get_it/get_it.dart';
import 'package:my_portfolio/core/controllers/app_theme_controller.dart';
import 'package:my_portfolio/core/services/analytics_app_launch_service.dart';
import 'package:my_portfolio/core/services/app_launch_service.dart';
import 'package:my_portfolio/core/services/firebase_app_check_service.dart';
import 'package:my_portfolio/core/services/firebase_bootstrap.dart';
import 'package:my_portfolio/core/services/firestore_request_handler.dart';
import 'package:my_portfolio/core/services/live_site.dart';
import 'package:my_portfolio/core/services/site_analytics_service.dart';
import 'package:my_portfolio/core/services/theme_preference_store.dart';
import 'package:my_portfolio/features/contact/data/repositories/email_js_contact_repository.dart';
import 'package:my_portfolio/features/contact/domain/repositories/contact_repository.dart';
import 'package:my_portfolio/features/contact/presentation/controllers/contact_controller.dart';
import 'package:my_portfolio/features/neon_protocol/data/repositories/local_game_records_repository.dart';
import 'package:my_portfolio/features/neon_protocol/data/repositories/local_game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_records_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_settings_repository.dart';
import 'package:my_portfolio/features/newsletter/data/datasources/newsletter_remote_data_source.dart';
import 'package:my_portfolio/features/newsletter/data/repositories/buttondown_newsletter_repository.dart';
import 'package:my_portfolio/features/newsletter/domain/repositories/newsletter_repository.dart';
import 'package:my_portfolio/features/newsletter/presentation/controllers/newsletter_controller.dart';
import 'package:my_portfolio/features/projects/data/repositories/static_projects_repository.dart';
import 'package:my_portfolio/features/projects/domain/repositories/projects_repository.dart';
import 'package:my_portfolio/features/projects/presentation/controllers/work_controller.dart';
import 'package:my_portfolio/firebase_options.dart';

final GetIt getIt = GetIt.instance;

void setupDependencies() {
  if (getIt.isRegistered<AppLaunchService>()) {
    return;
  }

  final liveSite = LiveSite(Uri.base);

  // Analytics and sign-ups wait on this; on a copy of the site it refuses them.
  Future<void> liveFirebase() async {
    liveSite.requireLive();
    await getIt.get<FirebaseBootstrap>().ensureInitialized();
  }

  getIt
    ..registerLazySingleton<ThemePreferenceStore>(ThemePreferenceStore.new)
    ..registerLazySingleton<AppThemeController>(
      () => AppThemeController(store: getIt<ThemePreferenceStore>()),
    )
    ..registerLazySingleton<FirebaseFirestore>(
      () => FirebaseFirestore.instance,
    )
    ..registerLazySingleton<FirebaseAnalytics>(
      () => FirebaseAnalytics.instance,
    )
    // Must match the region configured on the functions in functions/src.
    ..registerLazySingleton<FirebaseFunctions>(
      () => FirebaseFunctions.instanceFor(region: 'australia-southeast1'),
    )
    ..registerLazySingleton<FirebaseAppCheckService>(
      FirebaseAppCheckService.new,
    )
    ..registerLazySingleton<FirebaseBootstrap>(
      () => FirebaseBootstrap(
        initialize: () async {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
          await getIt.get<FirebaseAppCheckService>().activate();
        },
      ),
    )
    ..registerLazySingleton<FirestoreRequestHandler>(
      () => FirestoreRequestHandler(
        ready: getIt.get<FirebaseBootstrap>().ensureInitialized,
      ),
    )
    ..registerLazySingleton<SiteAnalyticsService>(
      () => SiteAnalyticsService(
        analytics: getIt.get<FirebaseAnalytics>,
        ready: liveFirebase,
      ),
    )
    ..registerLazySingleton<AppLaunchService>(
      () => AnalyticsAppLaunchService(
        inner: const UrlLauncherAppLaunchService(),
        analytics: getIt.get<SiteAnalyticsService>(),
      ),
    )
    ..registerLazySingleton<ContactRepository>(
      () => EmailJsContactRepository(
        analytics: getIt.get<SiteAnalyticsService>(),
        requireLiveSite: liveSite.requireLive,
      ),
    )
    ..registerLazySingleton<NewsletterRemoteDataSource>(
      () => NewsletterRemoteDataSource(
        functions: getIt.get<FirebaseFunctions>,
        ready: liveFirebase,
      ),
    )
    ..registerLazySingleton<NewsletterRepository>(
      () => ButtondownNewsletterRepository(
        remoteDataSource: getIt.get<NewsletterRemoteDataSource>(),
      ),
    )
    ..registerLazySingleton<ProjectsRepository>(
      StaticProjectsRepository.new,
    )
    ..registerFactory(
      () => ContactController(
        contactRepository: getIt.get<ContactRepository>(),
        launchService: getIt.get<AppLaunchService>(),
      ),
    )
    ..registerFactory(
      () => NewsletterController(
        newsletterRepository: getIt.get<NewsletterRepository>(),
      ),
    )
    ..registerFactory(
      () => WorkController(
        launchService: getIt.get<AppLaunchService>(),
        projectsRepository: getIt.get<ProjectsRepository>(),
      ),
    )
    ..registerLazySingleton<GameSettingsRepository>(
      LocalGameSettingsRepository.new,
    )
    ..registerLazySingleton<GameRecordsRepository>(
      LocalGameRecordsRepository.new,
    );
}
