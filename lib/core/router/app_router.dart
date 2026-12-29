import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/cubit/auth_cubit.dart';
import '../../features/auth/cubit/splash_cubit.dart';
import '../../features/auth/screen/auth_screen.dart';
import '../../features/auth/screen/splash_screen.dart';
import '../../features/booking/cubit/booking_cubit.dart';
import '../../features/booking/model/booking_profile_gate.dart';
import '../../features/booking/screen/booking_confirmed_screen.dart';
import '../../features/booking/screen/booking_details_screen.dart';
import '../../features/booking/screen/checkout_screen.dart';
import '../../features/booking/screen/pick_slot_screen.dart';
import '../../features/bookings/cubit/bookings_cubit.dart';
import '../../features/bookings/screen/booking_detail_screen.dart';
import '../../features/bookings/screen/bookings_screen.dart';
import '../../features/dashboard/screen/dashboard_shell.dart';
import '../../features/home/cubit/home_cubit.dart';
import '../../features/home/cubit/home_repository.dart';
import '../../features/home/cubit/venue_detail_cubit.dart';
import '../../features/home/cubit/venue_reviews_cubit.dart';
import '../../features/home/screen/court_detail_screen.dart';
import '../../features/home/screen/home_screen.dart';
import '../../features/home/screen/venue_detail_screen.dart';
import '../../features/home/screen/venue_reviews_screen.dart';
import '../../features/explore/cubit/explore_cubit.dart';
import '../../features/explore/screen/explore_screen.dart';
import '../../features/conversations/cubit/chat_cubit.dart';
import '../../features/conversations/cubit/conversations_cubit.dart';
import '../../features/conversations/cubit/conversations_repository.dart';
import '../../features/conversations/screen/chat_screen.dart';
import '../../features/conversations/screen/conversations_screen.dart';
import '../../features/notifications/cubit/notifications_cubit.dart';
import '../../features/notifications/screen/notifications_screen.dart';
import '../../features/profile/model/legal_doc.dart';
import '../../features/profile/screen/account_controls_screen.dart';
import '../../features/profile/screen/account_screen.dart';
import '../../features/profile/screen/edit_profile_screen.dart';
import '../../features/profile/screen/help_support_screen.dart';
import '../../features/profile/screen/language_screen.dart';
import '../../features/profile/screen/legal_doc_screen.dart';
import '../../features/profile/screen/legal_screen.dart';
import '../../features/profile/screen/my_reviews_screen.dart';
import '../../features/profile/screen/notification_settings_screen.dart';
import '../../features/profile/screen/payment_preference_screen.dart';
import '../../features/profile/screen/saved_venues_screen.dart';
import '../../features/profile/widgets/profile_scope.dart';
import '../../features/search/cubit/search_cubit.dart';
import '../../features/search/screen/search_screen.dart';
import '../../features/shop/cubit/shop_cubit.dart';
import '../../features/shop/cubit/shop_repository.dart';
import '../../features/shop/screen/product_screen.dart';
import '../../features/shop/screen/shop_cart_screen.dart';
import '../../features/shop/screen/shop_detail_screen.dart';
import '../../features/shop/screen/shop_list_screen.dart';
import '../../features/shop/screen/shop_orders_screen.dart';
import '../services/locator.dart';
import '../services/session_store.dart';

abstract final class AppRoutes {
  static const splash = '/';

  /// Single Areana auth route, like user-web `/auth`. `login` and
  /// `signup` are kept as aliases so every existing push site (splash,
  /// checkout, guest cards) lands on the same OTP flow without edits.
  static const auth = '/auth';
  static const login = auth;
  static const signup = auth;
  static const home = '/home';
  static const bookings = '/bookings';
  static const bookingDetail = '/bookings/detail';
  static const explore = '/explore';
  static const messages = '/chats';
  static const games = messages;
  static const chat = '/chat';
  static const notificationsSegment = 'notifications';
  static const notifications = '/$notificationsSegment';
  static const account = '/account';
  static const editProfile = '/account/edit';
  static const accountControls = '/account/controls';
  static const notificationSettings = '/account/notifications';
  static const language = '/account/language';
  static const paymentPreference = '/account/payment';
  static const savedVenues = '/account/saved-venues';
  static const myReviews = '/account/reviews';
  static const helpSupport = '/account/help';
  static const legal = '/account/legal';
  static const legalDoc = '/account/legal-doc';
  static const search = '/search';
  static const venueDetail = '/venue';
  static const courtDetail = '/court';
  static const pickSlot = '/booking/slot';
  static const bookingDetails = '/booking/details';
  static const checkout = '/booking/checkout';
  static const bookingConfirmed = '/booking/confirmed';
  static const shop = '/shop';
  static const shopProduct = '/shop/product';
  static const shopCart = '/shop/cart';
  static const shopOrders = '/shop/orders';
}

GoRouter createAppRouter({GlobalKey<NavigatorState>? navigatorKey}) {
  final session = getIt<SessionStore>();
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: session.isAuthenticated
        ? (session.user!.isProfileCompleted ? AppRoutes.home : AppRoutes.auth)
        : AppRoutes.splash,
    redirect: (context, state) {
      if (session.isAuthenticated &&
          !session.user!.isProfileCompleted &&
          state.uri.path != AppRoutes.auth &&
          !isBookingFlowPath(state.uri.path)) {
        return Uri(
          path: AppRoutes.auth,
          queryParameters: {'next': state.uri.toString()},
        ).toString();
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (context, state) {
          return _appPage(
            state,
            BlocProvider(
              create: (_) => getIt<SplashCubit>(),
              child: const SplashScreen(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.auth,
        pageBuilder: (context, state) {
          return _appPage(
            state,
            BlocProvider(
              create: (_) => getIt<AuthCubit>(),
              child: const AuthScreen(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.search,
        pageBuilder: (context, state) {
          return _appPage(
            state,
            BlocProvider(
              create: (_) => getIt<SearchCubit>(),
              child: const SearchScreen(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.notifications,
        redirect: (context, state) =>
            '${AppRoutes.home}/${AppRoutes.notificationsSegment}',
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        pageBuilder: (context, state) =>
            _appPage(state, const ProfileScope(child: EditProfileScreen())),
      ),
      GoRoute(
        path: AppRoutes.accountControls,
        pageBuilder: (context, state) =>
            _appPage(state, const ProfileScope(child: AccountControlsScreen())),
      ),
      GoRoute(
        path: AppRoutes.notificationSettings,
        pageBuilder: (context, state) => _appPage(
          state,
          const ProfileScope(child: NotificationSettingsScreen()),
        ),
      ),
      GoRoute(
        path: AppRoutes.language,
        pageBuilder: (context, state) =>
            _appPage(state, const ProfileScope(child: LanguageScreen())),
      ),
      GoRoute(
        path: AppRoutes.paymentPreference,
        pageBuilder: (context, state) => _appPage(
          state,
          const ProfileScope(child: PaymentPreferenceScreen()),
        ),
      ),
      GoRoute(
        path: AppRoutes.savedVenues,
        pageBuilder: (context, state) =>
            _appPage(state, const ProfileScope(child: SavedVenuesScreen())),
      ),
      GoRoute(
        path: AppRoutes.myReviews,
        pageBuilder: (context, state) =>
            _appPage(state, const ProfileScope(child: MyReviewsScreen())),
      ),
      GoRoute(
        path: AppRoutes.helpSupport,
        pageBuilder: (context, state) =>
            _appPage(state, const ProfileScope(child: HelpSupportScreen())),
      ),
      GoRoute(
        path: AppRoutes.legal,
        pageBuilder: (context, state) => _appPage(state, const LegalScreen()),
      ),
      GoRoute(
        path: '${AppRoutes.legalDoc}/:doc',
        pageBuilder: (context, state) {
          final type = LegalDocTypeX.fromPath(state.pathParameters['doc']);
          if (type == null) {
            return _appPage(
              state,
              const Scaffold(body: Center(child: Text('Document not found'))),
            );
          }
          return _appPage(state, LegalDocScreen(type: type));
        },
      ),
      GoRoute(
        path: '${AppRoutes.chat}/:id',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _appPage(
            state,
            BlocProvider(
              create: (_) => ChatCubit(
                getIt<ConversationsRepository>(),
                conversationId: id,
                seed: ChatScreen.seedOf(state),
              ),
              child: ChatScreen(conversationId: id),
            ),
          );
        },
      ),
      GoRoute(
        path: '${AppRoutes.bookingDetail}/:id',
        pageBuilder: (context, state) {
          return _appPage(
            state,
            BlocProvider.value(
              value: getIt<BookingsCubit>(),
              child: BookingDetailEntry(
                bookingId: state.pathParameters['id'] ?? '',
                booking: BookingDetailScreen.resolve(state),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: '${AppRoutes.venueDetail}/:id/reviews',
        pageBuilder: (context, state) {
          final venue = VenueReviewsScreen.resolve(state);
          if (venue.id.isEmpty) {
            return _appPage(
              state,
              const Scaffold(body: Center(child: Text('Venue not found'))),
            );
          }
          return _appPage(
            state,
            BlocProvider(
              create: (_) =>
                  VenueReviewsCubit(getIt<HomeRepository>(), venue.id),
              child: VenueReviewsScreen(venue: venue),
            ),
          );
        },
      ),
      GoRoute(
        path: '${AppRoutes.venueDetail}/:id',
        pageBuilder: (context, state) {
          final venue = VenueDetailScreen.resolve(state);
          if (venue == null) {
            return _appPage(
              state,
              const Scaffold(body: Center(child: Text('Venue not found'))),
            );
          }
          return _appPage(
            state,
            BlocProvider(
              create: (_) =>
                  VenueDetailCubit(getIt<HomeRepository>(), venue.id),
              child: VenueDetailScreen(venue: venue),
            ),
          );
        },
      ),
      GoRoute(
        path: '${AppRoutes.courtDetail}/:id',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          if (id.isEmpty) {
            return _appPage(
              state,
              const Scaffold(body: Center(child: Text('Court not found'))),
            );
          }
          return _appPage(
            state,
            BlocProvider(
              create: (_) => CourtDetailCubit(getIt<HomeRepository>(), id),
              child: CourtDetailScreen(courtId: id),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.pickSlot,
        pageBuilder: (context, state) {
          return _appPage(
            state,
            BlocProvider.value(
              value: getIt<BookingCubit>(),
              child: const ProfileScope(child: PickSlotScreen()),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.bookingDetails,
        pageBuilder: (context, state) {
          return _appPage(
            state,
            BlocProvider.value(
              value: getIt<BookingCubit>(),
              child: const BookingDetailsScreen(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.checkout,
        pageBuilder: (context, state) {
          return _appPage(
            state,
            BlocProvider.value(
              value: getIt<BookingCubit>(),
              child: const CheckoutScreen(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.bookingConfirmed,
        pageBuilder: (context, state) {
          return _appPage(
            state,
            BlocProvider.value(
              value: getIt<BookingCubit>(),
              child: const BookingConfirmedScreen(),
            ),
            slide: false,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.shop,
        pageBuilder: (context, state) => _appPage(
          state,
          BlocProvider(
            create: (_) => ShopCubit(getIt<ShopRepository>()),
            child: const ShopListScreen(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.shopCart,
        pageBuilder: (context, state) => _appPage(
          state,
          BlocProvider(
            create: (_) => ShopCubit(getIt<ShopRepository>()),
            child: const ShopCartScreen(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.shopOrders,
        pageBuilder: (context, state) => _appPage(
          state,
          BlocProvider(
            create: (_) => ShopCubit(getIt<ShopRepository>()),
            child: const ShopOrdersScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '${AppRoutes.shopProduct}/:id',
        pageBuilder: (context, state) => _appPage(
          state,
          BlocProvider(
            create: (_) => ShopCubit(getIt<ShopRepository>()),
            child: ProductScreen(productId: state.pathParameters['id'] ?? ''),
          ),
        ),
      ),
      GoRoute(
        path: '${AppRoutes.shop}/:id',
        pageBuilder: (context, state) => _appPage(
          state,
          BlocProvider(
            create: (_) => ShopCubit(getIt<ShopRepository>()),
            child: ShopDetailScreen(shopId: state.pathParameters['id'] ?? ''),
          ),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return DashboardShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                pageBuilder: (context, state) {
                  return NoTransitionPage(
                    child: BlocProvider.value(
                      value: getIt<HomeCubit>(),
                      child: const HomeScreen(),
                    ),
                  );
                },
                routes: [_shellNotificationsRoute()],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.bookings,
                pageBuilder: (context, state) {
                  return NoTransitionPage(
                    child: BlocProvider.value(
                      value: getIt<BookingsCubit>(),
                      child: const BookingsScreen(),
                    ),
                  );
                },
                routes: [_shellNotificationsRoute()],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                pageBuilder: (context, state) {
                  return NoTransitionPage(
                    child: BlocProvider.value(
                      value: getIt<ExploreCubit>(),
                      child: const ExploreScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.messages,
                pageBuilder: (context, state) {
                  return NoTransitionPage(
                    child: BlocProvider.value(
                      value: getIt<ConversationsCubit>(),
                      child: const ConversationsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                pageBuilder: (context, state) {
                  return const NoTransitionPage(child: AccountScreen());
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

GoRoute _shellNotificationsRoute() {
  return GoRoute(
    path: AppRoutes.notificationsSegment,
    pageBuilder: (context, state) {
      return _appPage(
        state,
        BlocProvider.value(
          value: getIt<NotificationsCubit>()..refresh(),
          child: const NotificationsScreen(),
        ),
      );
    },
  );
}

CustomTransitionPage<void> _appPage(
  GoRouterState state,
  Widget child, {
  bool slide = true,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 360),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final fade = FadeTransition(opacity: curved, child: child);
      if (!slide) {
        return fade;
      }
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.04, 0.02),
          end: Offset.zero,
        ).animate(curved),
        child: fade,
      );
    },
  );
}
