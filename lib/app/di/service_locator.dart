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
import 'package:my_portfolio/core/services/site_analytics_service.dart';
import 'package:my_portfolio/core/services/theme_preference_store.dart';
import 'package:my_portfolio/features/blog_detail/data/datasources/blog_detail_remote_data_source.dart';
import 'package:my_portfolio/features/blog_detail/data/repositories/firestore_blog_detail_repository.dart';
import 'package:my_portfolio/features/blog_detail/data/services/blog_analytics_service.dart';
import 'package:my_portfolio/features/blog_detail/data/services/blog_engagement_local_store.dart';
import 'package:my_portfolio/features/blog_detail/domain/repositories/blog_detail_repository.dart';
import 'package:my_portfolio/features/blog_detail/domain/usecases/get_blog_post_use_case.dart';
import 'package:my_portfolio/features/blog_detail/presentation/controllers/blog_post_detail_controller.dart';
import 'package:my_portfolio/features/blog_list/data/datasources/blog_list_remote_data_source.dart';
import 'package:my_portfolio/features/blog_list/data/repositories/firestore_blog_list_repository.dart';
import 'package:my_portfolio/features/blog_list/domain/repositories/blog_list_repository.dart';
import 'package:my_portfolio/features/blog_list/domain/usecases/get_blog_posts_use_case.dart';
import 'package:my_portfolio/features/blog_list/presentation/controllers/blog_list_controller.dart';
import 'package:my_portfolio/features/contact/data/repositories/email_js_contact_repository.dart';
import 'package:my_portfolio/features/contact/domain/repositories/contact_repository.dart';
import 'package:my_portfolio/features/contact/presentation/controllers/contact_controller.dart';
import 'package:my_portfolio/features/marriage/data/firebase_marriage_table_repository.dart';
import 'package:my_portfolio/features/marriage/data/guest_store.dart';
import 'package:my_portfolio/features/marriage/domain/repositories/marriage_table_repository.dart';
import 'package:my_portfolio/features/marriage/presentation/controllers/marriage_table_controller.dart';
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
          if (_usesFirebaseEmulators) _pointAtEmulators();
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
        ready: getIt.get<FirebaseBootstrap>().ensureInitialized,
      ),
    )
    ..registerLazySingleton<AppLaunchService>(
      () => AnalyticsAppLaunchService(
        inner: const UrlLauncherAppLaunchService(),
        analytics: getIt.get<SiteAnalyticsService>(),
      ),
    )
    ..registerLazySingleton<BlogListRemoteDataSource>(
      () => BlogListRemoteDataSource(
        firestore: getIt.get<FirebaseFirestore>,
      ),
    )
    ..registerLazySingleton<BlogDetailRemoteDataSource>(
      () => BlogDetailRemoteDataSource(
        firestore: getIt.get<FirebaseFirestore>,
      ),
    )
    ..registerLazySingleton<BlogEngagementLocalStore>(
      BlogEngagementLocalStore.new,
    )
    ..registerLazySingleton<BlogAnalyticsService>(
      () => BlogAnalyticsService(
        analytics: getIt.get<FirebaseAnalytics>,
      ),
    )
    ..registerLazySingleton<ContactRepository>(
      () => EmailJsContactRepository(
        analytics: getIt.get<SiteAnalyticsService>(),
      ),
    )
    ..registerLazySingleton<NewsletterRemoteDataSource>(
      () => NewsletterRemoteDataSource(
        functions: getIt.get<FirebaseFunctions>,
        ready: getIt.get<FirebaseBootstrap>().ensureInitialized,
      ),
    )
    ..registerLazySingleton<NewsletterRepository>(
      () => ButtondownNewsletterRepository(
        remoteDataSource: getIt.get<NewsletterRemoteDataSource>(),
      ),
    )
    ..registerLazySingleton<BlogListRepository>(
      () => FirestoreBlogListRepositoryImpl(
        remoteDataSource: getIt.get<BlogListRemoteDataSource>(),
        requestHandler: getIt.get<FirestoreRequestHandler>(),
      ),
    )
    ..registerLazySingleton<GetBlogPostsUseCase>(
      () => GetBlogPostsUseCase(
        repository: getIt.get<BlogListRepository>(),
      ),
    )
    ..registerLazySingleton<BlogDetailRepository>(
      () => FirestoreBlogDetailRepositoryImpl(
        remoteDataSource: getIt.get<BlogDetailRemoteDataSource>(),
        requestHandler: getIt.get<FirestoreRequestHandler>(),
        analyticsService: getIt.get<BlogAnalyticsService>(),
        engagementLocalStore: getIt.get<BlogEngagementLocalStore>(),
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
    ..registerFactory(
      () => BlogListController(
        getBlogPosts: getIt.get<GetBlogPostsUseCase>(),
      ),
    )
    ..registerLazySingleton<GetBlogPostUseCase>(
      () => GetBlogPostUseCase(
        repository: getIt.get<BlogDetailRepository>(),
      ),
    )
    ..registerFactory(
      () => BlogPostDetailController(
        getBlogPost: getIt.get<GetBlogPostUseCase>(),
        blogDetailRepository: getIt.get<BlogDetailRepository>(),
        launchService: getIt.get<AppLaunchService>(),
      ),
    )
    ..registerLazySingleton<GameSettingsRepository>(
      LocalGameSettingsRepository.new,
    )
    ..registerLazySingleton<GameRecordsRepository>(
      LocalGameRecordsRepository.new,
    )
    ..registerLazySingleton<GuestStore>(GuestStore.new)
    ..registerLazySingleton<MarriageTableRepository>(
      () => FirebaseMarriageTableRepository(
        functions: getIt.get<FirebaseFunctions>,
        firestore: getIt.get<FirebaseFirestore>,
        ready: getIt.get<FirebaseBootstrap>().ensureInitialized,
        guest: getIt.get<GuestStore>(),
      ),
    )
    ..registerFactoryParam<MarriageTableController, String, void>(
      (tableId, _) => MarriageTableController(
        repository: getIt.get<MarriageTableRepository>(),
        guest: getIt.get<GuestStore>(),
        tableId: tableId,
      ),
    );
}

/// Set with `--dart-define=FIREBASE_EMULATORS=true` to play against
/// `firebase emulators:start` instead of the live project.
const bool _usesFirebaseEmulators = bool.fromEnvironment('FIREBASE_EMULATORS');

void _pointAtEmulators() {
  getIt.get<FirebaseFirestore>().useFirestoreEmulator('127.0.0.1', 8080);
  getIt.get<FirebaseFunctions>().useFunctionsEmulator('127.0.0.1', 5001);
}
