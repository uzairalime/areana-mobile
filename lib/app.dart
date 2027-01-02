import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:upgrader/upgrader.dart';

import 'core/config/app_config.dart';
import 'core/consts/app_strings.dart';
import 'core/deep_link/deep_link_service.dart';
import 'core/router/app_router.dart';
import 'core/services/analytics_service.dart';
import 'core/services/app_upgrader.dart';
import 'core/services/clarity_service.dart';
import 'core/services/crashlytics_service.dart';
import 'core/services/locator.dart';
import 'core/l10n/locale_cubit.dart';
import 'core/services/location/location_cubit.dart';
import 'core/services/notification/notification_service.dart';
import 'core/services/notification/push_messaging.dart';
import 'core/services/session_cubit.dart';
import 'core/services/session_state.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_unfocus.dart';
import 'core/widgets/app_upgrade_alert.dart';
import 'features/explore/cubit/explore_cubit.dart';
import 'features/notifications/cubit/notifications_cubit.dart';
import 'features/profile/cubit/profile_cubit.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final GoRouter _router = createAppRouter(navigatorKey: _navigatorKey);
  late final Upgrader _upgrader = createAppUpgrader();
  var _bootstrapped = false;

  @override
  void initState() {
    super.initState();
    _bootstrapServices();
  }

  Future<void> _bootstrapServices() async {
    if (_bootstrapped) return;
    _bootstrapped = true;
    await getIt<DeepLinkService>().attach(_router);
    await getIt<NotificationService>().initialize();
    await getIt<PushMessagingService>().initialize();
    if (AppConfig.isClarityEnabled) {
      final clarity = getIt<ClarityService>();
      clarity.bind();
      clarity.attachRouter(_router);
      clarity.syncSession(getIt<SessionCubit>().state);
    }
    final analytics = getIt<AnalyticsService>();
    analytics.attachRouter(_router);
    await analytics.syncSession(getIt<SessionCubit>().state);
    await getIt<CrashlyticsService>().syncSession(getIt<SessionCubit>().state);
  }

  @override
  void dispose() {
    getIt<DeepLinkService>().dispose();
    if (AppConfig.isClarityEnabled) {
      getIt<ClarityService>().dispose();
    }
    getIt<AnalyticsService>().dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<LocaleCubit>()),
        BlocProvider.value(value: getIt<SessionCubit>()),
        BlocProvider.value(value: getIt<LocationCubit>()),
        BlocProvider.value(value: getIt<ExploreCubit>()),
        BlocProvider.value(value: getIt<NotificationsCubit>()),
      ],
      child: BlocListener<SessionCubit, SessionState>(
        listenWhen: (previous, current) =>
            previous.user != current.user ||
            previous.isAuthenticated != current.isAuthenticated,
        listener: (context, state) {
          if (AppConfig.isClarityEnabled) {
            getIt<ClarityService>().syncSession(state);
          }
          getIt<AnalyticsService>().syncSession(state);
          getIt<CrashlyticsService>().syncSession(state);
          if (state.isAuthenticated) {
            getIt<DeepLinkService>().flushPending();
            getIt<ProfileCubit>().ensureLoaded();
          }
        },
        child: BlocBuilder<LocaleCubit, Locale>(
          builder: (context, locale) {
            return MaterialApp.router(
              title: AppStrings.appName,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              locale: locale,
              supportedLocales: const [Locale('en'), Locale('ur')],
              routerConfig: _router,
              builder: (context, child) {
                return Directionality(
                  textDirection: locale.languageCode == 'ur'
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  child: AppUpgradeAlert(
                    upgrader: _upgrader,
                    navigatorKey: _navigatorKey,
                    child: AppUnfocus(child: child ?? const SizedBox.shrink()),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
