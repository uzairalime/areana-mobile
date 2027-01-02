import 'dart:async';

import 'package:arana360/core/enums/app_loading.dart';
import 'package:arana360/core/services/api_result.dart';
import 'package:arana360/core/services/notification/notification_service.dart';
import 'package:arana360/core/services/recent_search_store.dart';
import 'package:arana360/core/services/session_cubit.dart';
import 'package:arana360/core/services/session_state.dart';
import 'package:arana360/core/services/session_store.dart';
import 'package:arana360/features/auth/cubit/auth_client.dart';
import 'package:arana360/features/auth/cubit/auth_cubit.dart';
import 'package:arana360/features/auth/cubit/auth_repository.dart';
import 'package:arana360/features/auth/model/auth_session.dart';
import 'package:arana360/features/auth/model/otp_models.dart';
import 'package:arana360/features/auth/model/user_model.dart';
import 'package:arana360/features/booking/cubit/booking_client.dart';
import 'package:arana360/features/booking/cubit/booking_cubit.dart';
import 'package:arana360/features/booking/cubit/booking_repository.dart';
import 'package:arana360/features/bookings/cubit/bookings_client.dart';
import 'package:arana360/features/bookings/cubit/bookings_cubit.dart';
import 'package:arana360/features/bookings/cubit/bookings_repository.dart';
import 'package:arana360/features/bookings/model/booking_filter_tab.dart';
import 'package:arana360/features/bookings/model/user_booking.dart';
import 'package:arana360/features/conversations/cubit/conversations_client.dart';
import 'package:arana360/features/conversations/cubit/conversations_cubit.dart';
import 'package:arana360/features/conversations/cubit/conversations_repository.dart';
import 'package:arana360/features/home/cubit/home_client.dart';
import 'package:arana360/features/home/cubit/home_cubit.dart';
import 'package:arana360/features/home/cubit/home_repository.dart';
import 'package:arana360/features/home/model/venue.dart';
import 'package:arana360/features/notifications/cubit/notifications_client.dart';
import 'package:arana360/features/notifications/cubit/notifications_cubit.dart';
import 'package:arana360/features/notifications/cubit/notifications_repository.dart';
import 'package:arana360/features/notifications/model/notification_type.dart';
import 'package:arana360/features/profile/cubit/profile_client.dart';
import 'package:arana360/features/profile/cubit/profile_cubit.dart';
import 'package:arana360/features/profile/cubit/profile_repository.dart';
import 'package:arana360/features/search/cubit/search_client.dart';
import 'package:arana360/features/search/cubit/search_cubit.dart';
import 'package:arana360/features/search/cubit/search_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/in_memory_secure_storage.dart';

// Every request stops at the interceptor. No test can contact a real backend.
class _Api {
  _Api() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          pending.add(_Request(options, handler));
        },
      ),
    );
  }

  final dio = Dio(BaseOptions(baseUrl: 'https://audit.invalid/api/'));
  final pending = <_Request>[];

  Future<_Request> take(String path) async {
    for (var i = 0; i < 100; i++) {
      final index = pending.indexWhere(
        (request) => request.options.path == path,
      );
      if (index >= 0) return pending.removeAt(index);
      await Future<void>.delayed(Duration.zero);
    }
    throw StateError('No queued request for $path');
  }
}

class _Request {
  _Request(this.options, this.handler);
  final RequestOptions options;
  final RequestInterceptorHandler handler;

  void respond(Object? data) => handler.resolve(
    Response<dynamic>(requestOptions: options, statusCode: 200, data: data),
  );
}

class _Notifications extends NotificationService {
  @override
  Future<void> show({
    required NotificationType type,
    required String title,
    required String body,
    String? link,
    String? id,
    int? notificationId,
  }) async {}
}

class _Session extends SessionCubit {
  _Session() : super(SessionStore());
  void signOut() => emit(const SessionState());
  void signIn(String id) => emit(
    SessionState(
      accessToken: 'test-token',
      user: UserModel(id: id, name: 'Player', email: '$id@example.com'),
    ),
  );
}

Future<SessionCubit> _persistedSession() async {
  final session = SessionCubit(
    SessionStore(secureStorage: InMemorySecureStorage()),
  );
  await session.applySession(
    const AuthSession(
      accessToken: 'test-token',
      user: UserModel(
        id: 'player',
        name: 'Player',
        email: 'player@example.com',
      ),
    ),
  );
  return session;
}

class _AuthRepository extends AuthRepository {
  _AuthRepository() : super(AuthClient(Dio()), _Session(), SessionStore());
  final persistence = Completer<ApiResult<AuthSession>>();

  @override
  Future<ApiResult<OtpVerifyResponse>> verifyOtp({
    required String email,
    required String code,
    String? name,
    String? phone,
    String? city,
    String? referralCode,
  }) async => ApiSuccess(
    OtpVerifyResponse.fromJson({
      'accessToken': 'access',
      'refreshToken': 'refresh',
      'user': {'id': 'player', 'email': email, 'name': 'Player'},
    }),
  );

  @override
  Future<ApiResult<AuthSession>> persistVerify(OtpVerifyResponse verify) =>
      persistence.future;
}

Map<String, dynamic> _court(String id) => {
  'id': id,
  'venueId': 'venue',
  'name': id,
  'sport': 'Football',
  'slotMinutes': 60,
  'pricePerHour': '3000',
};

Map<String, dynamic> _slots(String id, {int start = 600}) => {
  'courtId': id,
  'venueId': 'venue',
  'date': '2026-11-17',
  'slots': [
    for (var i = 0; i < 3; i++)
      {
        'startMinutes': start + i * 60,
        'endMinutes': start + (i + 1) * 60,
        'available': true,
        'price': '3000',
      },
  ],
};

Venue _venue(String id) => Venue(
  id: id,
  name: id,
  sport: 'Football',
  location: 'Lahore',
  priceFrom: 3000,
  amenities: const [],
  nextSlot: '',
  heroColor: Colors.green,
);

Map<String, dynamic> _page(
  List<Map<String, dynamic>> items, {
  int page = 1,
  bool more = false,
}) => {
  'items': items,
  'total': more ? 100 : items.length,
  'page': page,
  'limit': 20,
  'hasMore': more,
};

Map<String, dynamic> _cursor(
  List<Map<String, dynamic>> items, {
  bool more = false,
}) => {
  'items': items,
  'nextCursor': more ? 'cursor-next' : null,
  'total': items.length,
};

Map<String, dynamic> _venuePayload(
  String id,
  List<Map<String, dynamic>> courts,
) => {'id': id, 'name': id, 'maxAdvanceDays': 14, 'courts': courts};

Future<void> _startBooking(_Api api, BookingCubit cubit) async {
  final start = cubit.start(_venue('venue'));
  (await api.take('venues/venue'))
      .respond(_venuePayload('venue', [_court('one'), _court('two')]));
  (await api.take('courts/one/availability')).respond(_slots('one'));
  await start;
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });

  test('booking ignores availability for an older court selection', () async {
    final api = _Api();
    final cubit = BookingCubit(
      BookingRepository(BookingClient(api.dio)),
      _Notifications(),
    );
    addTearDown(cubit.close);
    await _startBooking(api, cubit);
    final first = cubit.selectCourt('two');
    final stale = await api.take('courts/two/availability');
    final second = cubit.selectCourt('one');
    (await api.take('courts/one/availability'))
        .respond(_slots('one', start: 900));
    await second;
    stale.respond(_slots('two', start: 600));
    await first;
    expect(cubit.state.selectedCourtId, 'one');
    expect(cubit.state.slots.first.startMinutes, 900);
  });

  test(
    'starting another venue ignores the older venue court response',
    () async {
      final api = _Api();
      final cubit = BookingCubit(
        BookingRepository(BookingClient(api.dio)),
        _Notifications(),
      );
      addTearDown(cubit.close);
      final old = cubit.start(_venue('old'));
      final oldRequest = await api.take('venues/old');
      final current = cubit.start(_venue('new'));
      (await api.take('venues/new'))
          .respond(_venuePayload('new', [_court('new-court')]));
      (await api.take('courts/new-court/availability'))
          .respond(_slots('new-court'));
      await current;
      oldRequest.respond(_venuePayload('old', [_court('old-court')]));
      await old;
      expect(cubit.state.venue?.id, 'new');
      expect(cubit.state.selectedCourtId, 'new-court');
    },
  );

  test(
    'promo responses and discounts are invalidated by slot changes',
    () async {
      final api = _Api();
      final cubit = BookingCubit(
        BookingRepository(BookingClient(api.dio)),
        _Notifications(),
      );
      addTearDown(cubit.close);
      await _startBooking(api, cubit);
      cubit.selectSlot(600);
      cubit.setPromoCode('SAVE');
      final validation = cubit.validatePromo();
      final request = await api.take('bookings/validate-promo');
      cubit.selectSlot(660);
      request.respond({
        'promo': {'code': 'SAVE', 'kind': 'flat', 'value': 500},
        'discount': 500,
      });
      await validation;
      expect(cubit.state.promo, isNull);
      expect(cubit.state.selectedStartMinutes, 600);
      expect(cubit.state.slotCount, 2);
      expect(cubit.state.total, 6000);
      expect(cubit.state.promoStatus, AppLoading.initial);
    },
  );

  test(
    'duplicate confirm sends one booking and preserves price guard payload',
    () async {
      final api = _Api();
      final cubit = BookingCubit(
        BookingRepository(BookingClient(api.dio)),
        _Notifications(),
      );
      addTearDown(cubit.close);
      await _startBooking(api, cubit);
      cubit.selectSlot(600);
      cubit.selectSlot(660);
      final confirmation = cubit.confirmBooking();
      final request = await api.take('bookings');
      expect(await cubit.confirmBooking(), isFalse);
      expect(request.options.data, containsPair('expectedTotal', 6000));
      expect(request.options.data, containsPair('slotCount', 2));
      cubit.selectSlot(660);
      expect(cubit.state.selectedStartMinutes, 600);
      expect(cubit.state.slotCount, 2);
      request.respond({
        'id': 'booking',
        'courtId': 'one',
        'venueId': 'venue',
        'date': '2026-11-17',
        'startMinutes': 600,
        'endMinutes': 720,
        'totalPrice': '6000',
        'status': 'pending',
      });
      expect(await confirmation, isTrue);
      expect(api.pending, isEmpty);
    },
  );

  test('changing date keeps pick-slot ready and only reloads slots', () async {
    final api = _Api();
    final cubit = BookingCubit(
      BookingRepository(BookingClient(api.dio)),
      _Notifications(),
    );
    addTearDown(cubit.close);
    await _startBooking(api, cubit);
    expect(cubit.state.status, AppLoading.success);
    expect(cubit.state.slotsStatus, AppLoading.success);
    final pending = cubit.selectDate(
      DateTime.now().add(const Duration(days: 1)),
    );
    expect(cubit.state.status, AppLoading.success);
    expect(cubit.state.slotsStatus, AppLoading.loading);
    expect(cubit.state.slots, isEmpty);
    (await api.take('courts/one/availability'))
        .respond(_slots('one', start: 720));
    await pending;
    expect(cubit.state.status, AppLoading.success);
    expect(cubit.state.slotsStatus, AppLoading.success);
    expect(cubit.state.slots.first.startMinutes, 720);
  });

  test(
    'tapping slots selects consecutive hours and tapping again unselects',
    () async {
      final api = _Api();
      final cubit = BookingCubit(
        BookingRepository(BookingClient(api.dio)),
        _Notifications(),
      );
      addTearDown(cubit.close);
      await _startBooking(api, cubit);

      cubit.selectSlot(600);
      expect(cubit.state.selectedStartMinutes, 600);
      expect(cubit.state.slotCount, 1);

      cubit.selectSlot(660);
      expect(cubit.state.selectedStartMinutes, 600);
      expect(cubit.state.slotCount, 2);
      expect(cubit.state.isSlotInSelection(600), isTrue);
      expect(cubit.state.isSlotInSelection(660), isTrue);

      cubit.selectSlot(660);
      expect(cubit.state.selectedStartMinutes, 600);
      expect(cubit.state.slotCount, 1);
      expect(cubit.state.isSlotInSelection(660), isFalse);

      cubit.selectSlot(600);
      expect(cubit.state.selectedStartMinutes, isNull);
      expect(cubit.state.canContinue, isFalse);
    },
  );

  test('clearing search invalidates in-flight results immediately', () async {
    final api = _Api();
    final cubit = SearchCubit(
      SearchRepository(SearchClient(api.dio), RecentSearchStore()),
    );
    addTearDown(cubit.close);
    cubit.onQueryChanged('old');
    final search = cubit.search('old');
    final request = await api.take('places/autocomplete');
    cubit.onQueryChanged('');
    request.respond(
      _page([
        {'id': 'old', 'primaryText': 'Old'},
      ]),
    );
    await search;
    expect(cubit.state.query, isEmpty);
    expect(cubit.state.places, isEmpty);
    expect(cubit.state.showIdle, isTrue);
  });

  test(
    'typing a new query discards old results before debounce fires',
    () async {
      final api = _Api();
      final cubit = SearchCubit(
        SearchRepository(SearchClient(api.dio), RecentSearchStore()),
      );
      addTearDown(cubit.close);
      final search = cubit.search('old');
      final request = await api.take('places/autocomplete');
      cubit.onQueryChanged('new');
      request.respond(
        _page([
          {'id': 'old', 'primaryText': 'Old'},
        ]),
      );
      await search;
      expect(cubit.state.query, 'new');
      expect(cubit.state.places, isEmpty);
    },
  );

  test(
    'home keeps the latest sport response when requests finish out of order',
    () async {
      final api = _Api();
      final cubit = HomeCubit(HomeRepository(HomeClient(api.dio)));
      addTearDown(cubit.close);
      for (final path in ['sports', 'venues/cities', 'banners']) {
        (await api.take(path)).respond([]);
      }
      (await api.take('venues')).respond(_page([]));
      await _flush();
      final first = cubit.selectSport('Football');
      final old = await api.take('venues');
      final latest = cubit.selectSport('Padel');
      final current = await api.take('venues');
      expect(current.options.queryParameters['sport'], 'Padel');
      current.respond(
        _page([
          {
            'id': 'new',
            'name': 'New',
            'sports': ['Padel'],
          },
        ]),
      );
      await latest;
      old.respond(
        _page([
          {'id': 'old', 'name': 'Old'},
        ]),
      );
      await first;
      expect(cubit.state.venues.single.id, 'new');
    },
  );

  test('chats discard an old appended page after refresh', () async {
    final api = _Api();
    final cubit = ConversationsCubit(
      ConversationsRepository(ConversationsClient(api.dio)),
    );
    addTearDown(cubit.close);
    (await api.take('conversations')).respond(
      _cursor([
        {'id': 'old', 'venueId': 'v', 'venueName': 'Old', 'title': 'Old'},
      ], more: true),
    );
    await _flush();
    final append = cubit.loadMore();
    final stale = await api.take('conversations');
    final refresh = cubit.refresh();
    (await api.take('conversations')).respond(
      _cursor([
        {
          'id': 'current',
          'venueId': 'v',
          'venueName': 'Arena',
          'title': 'Arena',
        },
      ]),
    );
    await refresh;
    stale.respond(
      _cursor([
        {
          'id': 'stale-page',
          'venueId': 'v',
          'venueName': 'Stale',
          'title': 'Stale',
        },
      ], more: true),
    );
    await append;
    expect(cubit.state.threads.map((thread) => thread.id), ['current']);
    expect(cubit.state.isLoadingMore, isFalse);
  });

  test(
    'notifications clear the old cursor and ignore stale pagination',
    () async {
      final api = _Api();
      final cubit = NotificationsCubit(
        NotificationsRepository(NotificationsClient(api.dio)),
      );
      addTearDown(cubit.close);
      (await api.take('notifications')).respond({
        'items': [
          {'id': 'old'},
        ],
        'nextCursor': 'older',
      });
      await _flush();
      final append = cubit.loadMore();
      final stale = await api.take('notifications');
      final refresh = cubit.refresh();
      (await api.take('notifications')).respond({
        'items': [
          {'id': 'current'},
        ],
        'nextCursor': null,
      });
      await refresh;
      stale.respond({
        'items': [
          {'id': 'stale-page'},
        ],
        'nextCursor': null,
      });
      await append;
      expect(cubit.state.items.map((item) => item.id), ['current']);
      expect(cubit.state.nextCursor, isNull);
      expect(cubit.state.isLoadingMore, isFalse);
    },
  );

  test(
    'notification badge stays off when every item is already read',
    () async {
      final api = _Api();
      final cubit = NotificationsCubit(
        NotificationsRepository(NotificationsClient(api.dio)),
      );
      addTearDown(cubit.close);
      (await api.take('notifications')).respond({
        'items': [
          {'id': 'read', 'readAt': '2026-01-01T00:00:00.000Z'},
        ],
        'nextCursor': null,
      });
      await _flush();
      expect(cubit.state.hasUnread, isFalse);
      expect(cubit.state.unreadCount, 0);
    },
  );

  test('notification badge turns on for unread inbox items', () async {
    final api = _Api();
    final cubit = NotificationsCubit(
      NotificationsRepository(NotificationsClient(api.dio)),
    );
    addTearDown(cubit.close);
    (await api.take('notifications')).respond({
      'items': [
        {'id': 'new'},
      ],
      'nextCursor': null,
    });
    await _flush();
    expect(cubit.state.hasUnread, isTrue);
    expect(cubit.state.unreadCount, 1);
  });

  test('unread-count endpoint can clear the app-bar badge', () async {
    final api = _Api();
    final cubit = NotificationsCubit(
      NotificationsRepository(NotificationsClient(api.dio)),
    );
    addTearDown(cubit.close);
    (await api.take('notifications')).respond({
      'items': [
        {'id': 'new'},
      ],
      'nextCursor': null,
    });
    await _flush();
    expect(cubit.state.hasUnread, isTrue);
    (await api.take('notifications/unread-count')).respond({'count': 0});
    await _flush();
    expect(cubit.state.hasUnread, isFalse);
    expect(cubit.state.unreadCount, 0);
  });

  test('mark all read clears the notification badge', () async {
    final api = _Api();
    final cubit = NotificationsCubit(
      NotificationsRepository(NotificationsClient(api.dio)),
    );
    addTearDown(cubit.close);
    (await api.take('notifications')).respond({
      'items': [
        {'id': 'new'},
      ],
      'nextCursor': null,
    });
    await _flush();
    final mark = cubit.markAllRead();
    (await api.take('notifications/read-all')).respond({'ok': true});
    await mark;
    expect(cubit.state.hasUnread, isFalse);
    expect(cubit.state.unreadCount, 0);
  });

  test('booking list discards an appended page after refresh', () async {
    final api = _Api();
    final cubit = BookingsCubit(BookingsRepository(BookingsClient(api.dio)));
    addTearDown(cubit.close);
    (await api.take('bookings/me')).respond(
      _page([
        {'id': 'old'},
      ], more: true),
    );
    await _flush();
    final append = cubit.loadMore();
    final stale = await api.take('bookings/me');
    final refresh = cubit.refresh();
    (await api.take('bookings/me')).respond(
      _page([
        {'id': 'current'},
      ]),
    );
    await refresh;
    stale.respond(
      _page([
        {'id': 'stale-page'},
      ], page: 2),
    );
    await append;
    expect(cubit.state.bookings.map((booking) => booking.id), ['current']);
    expect(cubit.state.isLoadingMore, isFalse);
  });

  test('ingested booking survives a stale first-page response', () async {
    final api = _Api();
    final cubit = BookingsCubit(BookingsRepository(BookingsClient(api.dio)));
    addTearDown(cubit.close);
    final initial = await api.take('bookings/me');
    cubit.ingestUpcoming(
      UserBooking.fromJson({
        'id': 'just-booked',
        'status': 'confirmed',
        'date': '2026-11-21',
        'startMinutes': 600,
        'endMinutes': 660,
        'venue': {'name': 'Arena'},
        'court': {'name': 'Court 1', 'sport': 'Football'},
      }),
    );
    expect(cubit.state.tab, BookingFilterTab.upcoming);
    expect(cubit.state.bookings.single.id, 'just-booked');
    initial.respond(
      _page([
        {'id': 'old'},
      ]),
    );
    await _flush();
    expect(cubit.state.bookings.map((booking) => booking.id), ['just-booked']);

    final refresh = cubit.refresh();
    (await api.take('bookings/me')).respond(
      _page([
        {'id': 'old'},
      ]),
    );
    await refresh;
    expect(cubit.state.bookings.map((booking) => booking.id), [
      'old',
      'just-booked',
    ]);
  });

  test(
    'favorites hydration is single flight and preserves optimistic saves',
    () async {
      final api = _Api();
      final session = _Session()..signIn('player');
      final cubit = ProfileCubit(
        ProfileRepository(ProfileClient(api.dio), session),
        session,
      );
      addTearDown(cubit.close);
      addTearDown(session.close);
      final hydration = cubit.ensureSavedVenueIds();
      final request = await api.take('favorites');
      await cubit.ensureSavedVenueIds();
      expect(api.pending, isEmpty);
      final save = cubit.saveVenue('local-save');
      (await api.take('favorites')).respond({});
      expect(await save, isTrue);
      request.respond({
        'items': [
          {
            'venue': {'id': 'server-save'},
          },
        ],
        'nextCursor': null,
      });
      await hydration;
      expect(
        cubit.state.savedVenueIds,
        containsAll(['local-save', 'server-save']),
      );
    },
  );

  test(
    'favorites from an older signed-in user do not populate another account',
    () async {
      final api = _Api();
      final session = _Session()..signIn('old-user');
      final cubit = ProfileCubit(
        ProfileRepository(ProfileClient(api.dio), session),
        session,
      );
      addTearDown(cubit.close);
      addTearDown(session.close);
      final old = cubit.ensureSavedVenueIds();
      final oldRequest = await api.take('favorites');
      session.signIn('new-user');
      final current = cubit.ensureSavedVenueIds();
      (await api.take('favorites')).respond({
        'items': [
          {
            'venue': {'id': 'new-save'},
          },
        ],
        'nextCursor': null,
      });
      await current;
      oldRequest.respond({
        'items': [
          {
            'venue': {'id': 'old-save'},
          },
        ],
        'nextCursor': null,
      });
      await old;
      expect(cubit.state.savedVenueIds, ['new-save']);
      session.signOut();
      await cubit.ensureSavedVenueIds();
      expect(cubit.state.savedVenueIds, isEmpty);
    },
  );

  test(
    'profile favourite count uses hydrated ids even if overview loads later',
    () async {
      final api = _Api();
      final session = await _persistedSession();
      final cubit = ProfileCubit(
        ProfileRepository(ProfileClient(api.dio), session),
        session,
      );
      addTearDown(cubit.close);
      addTearDown(session.close);

      final hydration = cubit.ensureSavedVenueIds();
      (await api.take('favorites')).respond({
        'items': [
          {
            'venue': {'id': 'venue-a'},
          },
          {
            'venue': {'id': 'venue-b'},
          },
        ],
        'nextCursor': null,
      });
      await hydration;
      expect(cubit.state.savedVenueIds, ['venue-a', 'venue-b']);

      final overview = cubit.load();
      (await api.take('users/me')).respond({
        'id': 'player',
        'name': 'Ali',
        'email': 'ali@arena.test',
        'reviewsCount': 1,
      });
      await overview;
      expect(cubit.state.overview?.stats.savedVenuesCount, 2);
    },
  );

  test('profile favourite count survives an overview refresh', () async {
    final api = _Api();
    final session = await _persistedSession();
    final cubit = ProfileCubit(
      ProfileRepository(ProfileClient(api.dio), session),
      session,
    );
    addTearDown(cubit.close);
    addTearDown(session.close);

    final overview = cubit.load();
    (await api.take('users/me'))
        .respond({'id': 'player', 'name': 'Ali', 'email': 'ali@arena.test'});
    await overview;

    final hydration = cubit.ensureSavedVenueIds();
    (await api.take('favorites')).respond({
      'items': [
        {
          'venue': {'id': 'venue-a'},
        },
        {
          'venue': {'id': 'venue-b'},
        },
      ],
      'nextCursor': null,
    });
    await hydration;
    expect(cubit.state.overview?.stats.savedVenuesCount, 2);

    final reload = cubit.load();
    (await api.take('users/me'))
        .respond({'id': 'player', 'name': 'Ali', 'email': 'ali@arena.test'});
    await reload;
    expect(cubit.state.overview?.stats.savedVenuesCount, 2);
  });

  test(
    'opening My Favourite writes the list length onto the profile count',
    () async {
      final api = _Api();
      final session = await _persistedSession();
      final cubit = ProfileCubit(
        ProfileRepository(ProfileClient(api.dio), session),
        session,
      );
      addTearDown(cubit.close);
      addTearDown(session.close);

      final overview = cubit.load();
      (await api.take('users/me'))
          .respond({'id': 'player', 'name': 'Ali', 'email': 'ali@arena.test'});
      await overview;
      expect(cubit.state.overview?.stats.savedVenuesCount, 0);

      final saved = cubit.loadSavedVenues();
      (await api.take('favorites')).respond({
        'items': [
          {
            'venue': {'id': 'venue-a', 'name': 'Court A'},
          },
          {
            'venue': {'id': 'venue-b', 'name': 'Court B'},
          },
        ],
        'nextCursor': null,
      });
      await saved;
      expect(cubit.state.savedVenues, hasLength(2));
      expect(cubit.state.overview?.stats.savedVenuesCount, 2);
    },
  );

  test('profile hub does not flash loading after overview is ready', () async {
    final api = _Api();
    final session = SessionCubit(
      SessionStore(secureStorage: InMemorySecureStorage()),
    );
    await session.applySession(
      const AuthSession(
        accessToken: 'test-token',
        user: UserModel(
          id: 'player',
          name: 'Player',
          email: 'player@example.com',
        ),
      ),
    );
    final cubit = ProfileCubit(
      ProfileRepository(ProfileClient(api.dio), session),
      session,
    );
    addTearDown(cubit.close);
    addTearDown(session.close);
    final first = cubit.ensureLoaded();
    (await api.take('users/me'))
        .respond({'id': 'player', 'name': 'Ali', 'email': 'ali@arena.test'});
    await first;
    expect(cubit.state.status, AppLoading.success);
    expect(cubit.state.overview?.user.id, 'player');

    cubit.ensureLoaded();
    expect(api.pending, isEmpty);
    expect(cubit.state.status, AppLoading.success);

    final reload = cubit.load();
    expect(cubit.state.status, AppLoading.success);
    (await api.take('users/me'))
        .respond({'id': 'player', 'name': 'Ali', 'email': 'ali@arena.test'});
    await reload;
    expect(cubit.state.status, AppLoading.success);
  });

  test(
    'complete-profile refreshes a hub cached from the incomplete login user',
    () async {
      final api = _Api();
      final session = SessionCubit(
        SessionStore(secureStorage: InMemorySecureStorage()),
      );
      await session.applySession(
        const AuthSession(
          accessToken: 'test-token',
          user: UserModel(
            id: 'player',
            name: '',
            email: 'new@arena.test',
            isProfileCompleted: false,
          ),
        ),
      );
      final cubit = ProfileCubit(
        ProfileRepository(ProfileClient(api.dio), session),
        session,
      );
      addTearDown(cubit.close);
      addTearDown(session.close);

      final first = cubit.ensureLoaded();
      (await api.take('users/me')).respond({
        'id': 'player',
        'name': '',
        'email': 'new@arena.test',
        'phone': '',
        'isComplete': false,
      });
      await first;
      expect(cubit.state.overview?.user.name, '');
      expect(cubit.state.overview?.user.isProfileCompleted, isFalse);

      await session.applyUser(
        const UserModel(
          id: 'player',
          name: 'Ali Khan',
          email: 'new@arena.test',
          phone: '03001234567',
          city: 'Lahore',
          isProfileCompleted: true,
        ),
      );
      expect(cubit.state.overview?.user.name, '');

      final refresh = cubit.ensureLoaded();
      expect(cubit.state.overview?.user.name, 'Ali Khan');
      expect(cubit.state.overview?.user.phone, '03001234567');
      (await api.take('users/me')).respond({
        'id': 'player',
        'name': 'Ali Khan',
        'email': 'new@arena.test',
        'phone': '03001234567',
        'city': 'Lahore',
        'isComplete': true,
      });
      await refresh;
      expect(cubit.state.overview?.user.name, 'Ali Khan');
      expect(cubit.state.overview?.user.phone, '03001234567');
      expect(session.state.user?.name, 'Ali Khan');
    },
  );

  test(
    'stale incomplete overview cannot overwrite a finished profile',
    () async {
      final api = _Api();
      final session = SessionCubit(
        SessionStore(secureStorage: InMemorySecureStorage()),
      );
      await session.applySession(
        const AuthSession(
          accessToken: 'test-token',
          user: UserModel(
            id: 'player',
            name: '',
            email: 'new@arena.test',
            isProfileCompleted: false,
          ),
        ),
      );
      final cubit = ProfileCubit(
        ProfileRepository(ProfileClient(api.dio), session),
        session,
      );
      addTearDown(cubit.close);
      addTearDown(session.close);

      final stale = cubit.ensureLoaded();
      final staleRequest = await api.take('users/me');
      await session.applyUser(
        const UserModel(
          id: 'player',
          name: 'Ali Khan',
          email: 'new@arena.test',
          phone: '03001234567',
          isProfileCompleted: true,
        ),
      );
      final fresh = cubit.ensureLoaded();
      staleRequest.respond({
        'id': 'player',
        'name': '',
        'email': 'new@arena.test',
        'phone': '',
        'isComplete': false,
      });
      await stale;
      expect(session.state.user?.name, 'Ali Khan');
      expect(session.state.user?.isProfileCompleted, isTrue);

      (await api.take('users/me')).respond({
        'id': 'player',
        'name': 'Ali Khan',
        'email': 'new@arena.test',
        'phone': '03001234567',
        'isComplete': true,
      });
      await fresh;
      expect(cubit.state.overview?.user.name, 'Ali Khan');
      expect(cubit.state.overview?.user.phone, '03001234567');
      expect(session.state.user?.name, 'Ali Khan');
    },
  );

  testWidgets(
    'OTP verification waits for persistence and reports save failures',
    (tester) async {
      final repository = _AuthRepository();
      final cubit = AuthCubit(repository);
      addTearDown(cubit.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: cubit.otpFormKey,
              child: TextFormField(controller: cubit.otpController),
            ),
          ),
        ),
      );
      cubit.emailController.text = 'player@example.com';
      cubit.otpController.text = '1234';
      var completed = false;
      final verification = cubit.verifyCode().then((_) => completed = true);
      await tester.pump();
      expect(completed, isFalse);
      expect(cubit.state.status, AppLoading.loading);
      repository.persistence.complete(
        const ApiError(message: 'Storage unavailable'),
      );
      await verification;
      expect(cubit.state.status, AppLoading.error);
      expect(cubit.state.errorMessage, 'Storage unavailable');
    },
  );
}
