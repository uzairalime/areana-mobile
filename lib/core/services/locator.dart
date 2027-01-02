import 'dart:async';

import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../../features/auth/cubit/auth_client.dart';
import '../../features/auth/cubit/auth_cubit.dart';
import '../../features/auth/cubit/auth_repository.dart';
import '../../features/auth/cubit/social_auth.dart';
import '../../features/auth/cubit/splash_cubit.dart';
import '../../features/booking/cubit/booking_client.dart';
import '../../features/booking/cubit/booking_cubit.dart';
import '../../features/booking/cubit/booking_repository.dart';
import '../../features/bookings/cubit/bookings_client.dart';
import '../../features/bookings/cubit/bookings_cubit.dart';
import '../../features/bookings/cubit/bookings_repository.dart';
import '../../features/bookings/cubit/disputes_client.dart';
import '../../features/explore/cubit/explore_cubit.dart';
import '../../features/home/cubit/home_client.dart';
import '../../features/home/cubit/home_cubit.dart';
import '../../features/home/cubit/home_repository.dart';
import '../../features/conversations/cubit/conversations_client.dart';
import '../../features/conversations/cubit/conversations_cubit.dart';
import '../../features/conversations/cubit/conversations_repository.dart';
import '../../features/notifications/cubit/device_token_client.dart';
import '../../features/notifications/cubit/device_token_repository.dart';
import '../../features/notifications/cubit/notifications_client.dart';
import '../../features/notifications/cubit/notifications_cubit.dart';
import '../../features/notifications/cubit/notifications_repository.dart';
import '../../features/support/cubit/support_client.dart';
import '../../features/support/cubit/support_repository.dart';
import '../../features/profile/cubit/profile_client.dart';
import '../../features/profile/cubit/profile_cubit.dart';
import '../../features/profile/cubit/profile_repository.dart';
import '../../features/shop/cubit/shop_client.dart';
import '../../features/shop/cubit/shop_repository.dart';
import '../../features/search/cubit/search_client.dart';
import '../../features/search/cubit/search_cubit.dart';
import '../../features/search/cubit/search_repository.dart';
import '../deep_link/deep_link_service.dart';
import '../l10n/locale_cubit.dart';
import 'dio_service.dart';
import 'in_app_review_service.dart';
import 'location/location_cubit.dart';
import 'location/location_service.dart';
import 'notification/notification_service.dart';
import 'notification/push_messaging.dart';
import 'notification/remote_notification_bridge.dart';
import 'analytics_service.dart';
import 'clarity_service.dart';
import 'crashlytics_service.dart';
import 'explore_session_store.dart';
import 'recent_search_store.dart';
import 'session_cubit.dart';
import 'session_store.dart';
import 'token_store.dart';

final GetIt getIt = GetIt.instance;

T? maybeGet<T extends Object>() => getIt.isRegistered<T>() ? getIt<T>() : null;

void setupLocator() {
  getIt
    ..registerLazySingleton<LocaleCubit>(LocaleCubit.new)
    ..registerLazySingleton<SessionStore>(SessionStore.new)
    ..registerLazySingleton<SessionCubit>(
      () => SessionCubit(getIt<SessionStore>()),
    )
    ..registerLazySingleton<DeepLinkService>(
      () => DeepLinkService(getIt<SessionStore>()),
    )
    ..registerLazySingleton<NotificationService>(NotificationService.new)
    ..registerLazySingleton<RemoteNotificationBridge>(
      () => RemoteNotificationBridge(getIt<NotificationService>()),
    )
    ..registerLazySingleton<DeviceTokenClient>(
      () => DeviceTokenClient(getIt<Dio>()),
    )
    ..registerLazySingleton<DeviceTokenRepository>(
      () => DeviceTokenRepository(getIt<DeviceTokenClient>()),
    )
    ..registerLazySingleton<PushMessagingService>(
      () => PushMessagingService(
        tokens: getIt<DeviceTokenRepository>(),
        session: getIt<SessionStore>(),
        deepLinks: getIt<DeepLinkService>(),
        onForegroundInbox: () {
          getIt<NotificationsCubit>().refreshUnread();
        },
        presentBanner: ({required data, title, body}) {
          unawaited(
            getIt<RemoteNotificationBridge>().showFromRemoteData(
              data: data,
              title: title,
              body: body,
            ),
          );
        },
      ),
    )
    ..registerLazySingleton<LocationService>(LocationService.new)
    ..registerLazySingleton<LocationCubit>(
      () => LocationCubit(getIt<LocationService>()),
    )
    ..registerLazySingleton<ClarityService>(ClarityService.new)
    ..registerLazySingleton<AnalyticsService>(AnalyticsService.new)
    ..registerLazySingleton<CrashlyticsService>(CrashlyticsService.new)
    ..registerLazySingleton<InAppReviewService>(InAppReviewService.new)
    ..registerLazySingleton<TokenStore>(() => TokenStore(getIt<SessionStore>()))
    ..registerLazySingleton<Dio>(DioService.create)
    ..registerLazySingleton<AuthClient>(() => AuthClient(getIt<Dio>()))
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepository(
        getIt<AuthClient>(),
        getIt<SessionCubit>(),
        getIt<SessionStore>(),
        push: getIt<PushMessagingService>(),
      ),
    )
    ..registerLazySingleton<HomeClient>(() => HomeClient(getIt<Dio>()))
    ..registerLazySingleton<HomeRepository>(
      () => HomeRepository(getIt<HomeClient>()),
    )
    ..registerLazySingleton<RecentSearchStore>(RecentSearchStore.new)
    ..registerLazySingleton<ShopClient>(() => ShopClient(getIt<Dio>()))
    ..registerLazySingleton<ShopRepository>(
      () => ShopRepository(getIt<ShopClient>()),
    )
    ..registerLazySingleton<SearchClient>(() => SearchClient(getIt<Dio>()))
    ..registerLazySingleton<SearchRepository>(
      () => SearchRepository(getIt<SearchClient>(), getIt<RecentSearchStore>()),
    )
    ..registerLazySingleton<BookingClient>(() => BookingClient(getIt<Dio>()))
    ..registerLazySingleton<BookingRepository>(
      () => BookingRepository(getIt<BookingClient>()),
    )
    ..registerLazySingleton<BookingCubit>(
      () => BookingCubit(
        getIt<BookingRepository>(),
        getIt<NotificationService>(),
        bookings: getIt<BookingsRepository>(),
        auth: getIt<AuthRepository>(),
        profile: getIt<ProfileRepository>(),
        session: getIt<SessionCubit>(),
      ),
    )
    ..registerLazySingleton<BookingsClient>(() => BookingsClient(getIt<Dio>()))
    ..registerLazySingleton<DisputesClient>(() => DisputesClient(getIt<Dio>()))
    ..registerLazySingleton<BookingsRepository>(
      () => BookingsRepository(getIt<BookingsClient>()),
    )
    ..registerLazySingleton<BookingsCubit>(
      () => BookingsCubit(getIt<BookingsRepository>(), getIt<SessionCubit>()),
    )
    ..registerLazySingleton<NotificationsClient>(
      () => NotificationsClient(getIt<Dio>()),
    )
    ..registerLazySingleton<NotificationsRepository>(
      () => NotificationsRepository(getIt<NotificationsClient>()),
    )
    ..registerLazySingleton<NotificationsCubit>(
      () => NotificationsCubit(
        getIt<NotificationsRepository>(),
        getIt<SessionCubit>(),
      ),
    )
    ..registerLazySingleton<ConversationsClient>(
      () => ConversationsClient(getIt<Dio>()),
    )
    ..registerLazySingleton<ConversationsRepository>(
      () => ConversationsRepository(getIt<ConversationsClient>()),
    )
    ..registerLazySingleton<ConversationsCubit>(
      () => ConversationsCubit(
        getIt<ConversationsRepository>(),
        getIt<SessionCubit>(),
      ),
    )
    ..registerLazySingleton<SupportClient>(() => SupportClient(getIt<Dio>()))
    ..registerLazySingleton<SupportRepository>(
      () => SupportRepository(getIt<SupportClient>()),
    )
    ..registerLazySingleton<ProfileClient>(() => ProfileClient(getIt<Dio>()))
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepository(getIt<ProfileClient>(), getIt<SessionCubit>()),
    )
    ..registerLazySingleton<SocialAuth>(DeviceSocialAuth.new)
    ..registerFactory<AuthCubit>(
      () => AuthCubit(getIt<AuthRepository>(), socialAuth: getIt<SocialAuth>()),
    )
    ..registerFactory<SplashCubit>(() => SplashCubit(getIt<SessionCubit>()))
    ..registerLazySingleton<HomeCubit>(() => HomeCubit(getIt<HomeRepository>()))
    ..registerLazySingleton<ExploreSessionStore>(ExploreSessionStore.new)
    ..registerLazySingleton<ExploreCubit>(
      () => ExploreCubit(getIt<HomeRepository>(), getIt<ExploreSessionStore>()),
    )
    ..registerFactory<SearchCubit>(() => SearchCubit(getIt<SearchRepository>()))
    ..registerLazySingleton<ProfileCubit>(
      () => ProfileCubit(getIt<ProfileRepository>(), getIt<SessionCubit>()),
    );
}
