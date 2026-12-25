import 'dart:async';
import 'dart:io';

import 'package:arana360/features/games/cubit/games_client.dart';
import 'package:arana360/features/home/cubit/home_client.dart';
import 'package:arana360/features/notifications/cubit/notifications_client.dart';
import 'package:arana360/features/profile/cubit/profile_client.dart';
import 'package:arana360/features/support/cubit/support_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';

void main() {
  group('profile avatar upload', () {
    late Directory dir;
    late File photo;

    setUp(() async {
      // A fresh folder per test: on Windows the multipart stream can still
      // hold the file when the test ends, so a shared path stays locked.
      dir = await Directory.systemTemp.createTemp('arana-avatar-contract');
      photo = File('${dir.path}/avatar.jpg');
      await photo.writeAsBytes(const [0xFF, 0xD8, 0xFF, 0xD9]);
    });

    tearDown(() async {
      try {
        await dir.delete(recursive: true);
      } on FileSystemException {
        // still held by the upload stream; the OS temp cleanup removes it
      }
    });

    test('posts multipart image to users/me/avatar and reads avatarUrl', () async {
      final api = _Api((_) => jsonResponse({'avatarUrl': 'https://cdn.test/a.jpg'}));
      addTearDown(api.close);
      final result = await ProfileClient(api.dio).uploadAvatar(photo.path);
      final request = api.requests.single;
      expect(request.method, 'POST');
      expect(request.path, 'users/me/avatar');
      expect(request.data, isA<FormData>());
      final form = request.data as FormData;
      expect(form.files.single.key, 'image');
      expect(form.files.single.value.filename, 'avatar.jpg');
      expect(result.dataOrNull, 'https://cdn.test/a.jpg');
    });

    test('rejects an empty avatar payload', () async {
      final api = _Api((_) => jsonResponse({'blurhash': '00'}));
      addTearDown(api.close);
      final result = await ProfileClient(api.dio).uploadAvatar(photo.path);
      expect(result.isError, isTrue);
      expect(result.errorOrNull!.message, 'Photo was not saved');
    });

    test('maps 401 and 400 without treating them as success', () async {
      final unauthorized = _Api(
        (_) => jsonResponse(
          {'message': 'Unauthorized'},
          statusCode: 401,
        ),
      );
      addTearDown(unauthorized.close);
      final denied = await ProfileClient(unauthorized.dio).uploadAvatar(photo.path);
      expect(denied.errorOrNull!.statusCode, 401);
      expect(denied.errorOrNull!.message, 'Unauthorized');

      final invalid = _Api(
        (_) => jsonResponse(
          {'message': 'No image file uploaded'},
          statusCode: 400,
        ),
      );
      addTearDown(invalid.close);
      final bad = await ProfileClient(invalid.dio).uploadAvatar(photo.path);
      expect(bad.errorOrNull!.statusCode, 400);
      expect(bad.errorOrNull!.message, 'No image file uploaded');
    });
  });

  group('games client', () {
    test('list sends filters, page, and parses one open game', () async {
      final api = _Api(
        (_) => jsonResponse({
          'items': [
            {
              'id': 'game-1',
              'sport': 'Football',
              'city': 'Lahore',
              'date': '2026-12-04',
              'startMinutes': 1080,
              'playersNeeded': 4,
              'status': 'open',
              'pricePerPlayer': '750.50',
            },
          ],
          'total': 1,
          'page': 2,
          'limit': 10,
          'hasMore': false,
        }),
      );
      addTearDown(api.close);
      final result = await GamesClient(api.dio).fetchGames(
        sport: 'Football',
        city: 'Lahore',
        date: '2026-12-04',
        page: 2,
        limit: 10,
      );
      final request = api.requests.single;
      expect(request.method, 'GET');
      expect(request.path, 'game-posts');
      expect(request.queryParameters, {
        'sport': 'Football',
        'city': 'Lahore',
        'date': '2026-12-04',
        'status': 'open',
        'page': 2,
        'limit': 10,
      });
      final game = result.dataOrNull!.items.single;
      expect(game.id, 'game-1');
      expect(game.pricePerPlayer, 750.5);
      expect(result.dataOrNull!.page, 2);
      expect(result.dataOrNull!.hasMore, isFalse);
    });

    test('omits blank filters and keeps the default open status', () async {
      final api = _Api((_) => jsonResponse({'items': [], 'total': 0}));
      addTearDown(api.close);
      final result = await GamesClient(api.dio).fetchGames(
        sport: '',
        city: null,
      );
      expect(api.requests.single.queryParameters.containsKey('sport'), isFalse);
      expect(api.requests.single.queryParameters['status'], 'open');
      expect(result.dataOrNull!.items, isEmpty);
      expect(result.dataOrNull!.total, 0);
    });

    test('create posts only the fields the caller supplied', () async {
      final api = _Api(
        (_) => jsonResponse({
          'id': 'game-2',
          'sport': 'Padel',
          'city': 'Karachi',
          'date': '2026-12-05',
          'startMinutes': 600,
          'playersNeeded': 3,
        }),
      );
      addTearDown(api.close);
      final result = await GamesClient(api.dio).createGame(
        bookingId: 'booking-9',
        playersNeeded: 3,
        squadSize: 8,
        level: '',
        note: '  bring bibs  ',
      );
      expect(api.requests.single.method, 'POST');
      expect(api.requests.single.path, 'game-posts');
      expect(api.requests.single.data, {
        'bookingId': 'booking-9',
        'playersNeeded': 3,
        'squadSize': 8,
        'note': 'bring bibs',
      });
      expect(result.dataOrNull!.id, 'game-2');
    });

    test('join, leave, delete, accept, and reject use their own paths', () async {
      final api = _Api((_) => jsonResponse({'ok': true}));
      addTearDown(api.close);
      final client = GamesClient(api.dio);
      await client.joinGame('game-1');
      await client.leaveGame('game-1');
      await client.deleteGame('game-1');
      await client.acceptRequest(postId: 'game-1', participantId: 'player-2');
      await client.rejectRequest(postId: 'game-1', participantId: 'player-3');
      expect(api.requests.map((request) => request.method), [
        'POST',
        'POST',
        'DELETE',
        'POST',
        'POST',
      ]);
      expect(api.requests.map((request) => request.path), [
        'game-posts/game-1/join',
        'game-posts/game-1/leave',
        'game-posts/game-1',
        'game-posts/game-1/requests/player-2/accept',
        'game-posts/game-1/requests/player-3/reject',
      ]);
    });

    test('detail rejects a non-object and a 404 stays an error', () async {
      final empty = _Api((_) => jsonResponse(null));
      addTearDown(empty.close);
      final missing = await GamesClient(empty.dio).fetchGame('game-1');
      expect(missing.errorOrNull!.message, 'Unexpected response');

      final missingGame = _Api(
        (_) => jsonResponse({'message': 'Game not found'}, statusCode: 404),
      );
      addTearDown(missingGame.close);
      final notFound = await GamesClient(missingGame.dio).fetchGame('gone');
      expect(notFound.errorOrNull!.statusCode, 404);
      expect(notFound.errorOrNull!.message, 'Game not found');
    });

    test('422 validation and 500 stay on the error side', () async {
      final invalid = _Api(
        (_) => jsonResponse(
          {
            'message': 'playersNeeded must be positive',
            'errors': {'playersNeeded': 'min'},
          },
          statusCode: 422,
        ),
      );
      addTearDown(invalid.close);
      final rejected = await GamesClient(invalid.dio).createGame(
        bookingId: 'booking-1',
        playersNeeded: 0,
      );
      expect(rejected.errorOrNull!.statusCode, 422);
      expect(rejected.errorOrNull!.errors, {'playersNeeded': 'min'});

      final down = _Api(
        (_) => jsonResponse({'message': 'Internal server error'}, statusCode: 500),
      );
      addTearDown(down.close);
      final failed = await GamesClient(down.dio).joinGame('game-1');
      expect(failed.errorOrNull!.statusCode, 500);
    });
  });

  group('home discovery errors', () {
    test('venues request keeps query, type, and an empty page', () async {
      final api = _Api(
        (_) => jsonResponse({
          'items': [],
          'total': 0,
          'page': 1,
          'limit': 20,
        }),
      );
      addTearDown(api.close);
      final result = await HomeClient(api.dio).fetchVenues(
        city: 'Lahore',
        sport: 'Football',
        page: 1,
      );
      expect(api.requests.single.method, 'GET');
      expect(api.requests.single.path, 'venues');
      expect(api.requests.single.queryParameters['city'], 'Lahore');
      expect(api.requests.single.queryParameters['sport'], 'Football');
      expect(api.requests.single.queryParameters['type'], 'all');
      expect(result.dataOrNull!.items, isEmpty);
    });

    test('403, timeout, offline, and malformed JSON do not throw', () async {
      final forbidden = _Api(
        (_) => jsonResponse({'message': 'Forbidden'}, statusCode: 403),
      );
      addTearDown(forbidden.close);
      final denied = await HomeClient(forbidden.dio).fetchVenues();
      expect(denied.errorOrNull!.statusCode, 403);
      expect(denied.errorOrNull!.message, 'Forbidden');

      final timeout = _Api(
        (request) => throw DioException(
          requestOptions: request,
          type: DioExceptionType.connectionTimeout,
          message: 'Connection timed out',
        ),
      );
      addTearDown(timeout.close);
      final timedOut = await HomeClient(timeout.dio).fetchVenues();
      expect(timedOut.isError, isTrue);
      expect(
        timedOut.errorOrNull!.message,
        'The request took too long. Check your internet connection and try again.',
      );

      final offline = _Api(
        (request) => throw DioException(
          requestOptions: request,
          type: DioExceptionType.connectionError,
          message: 'Failed host lookup',
        ),
      );
      addTearDown(offline.close);
      final disconnected = await HomeClient(offline.dio).fetchCities();
      expect(disconnected.isError, isTrue);
      expect(
        disconnected.errorOrNull!.message,
        'Could not reach Sportivo. Check your internet connection and try again.',
      );

      final broken = _Api(
        (_) => ResponseBody.fromString(
          '{',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
      addTearDown(broken.close);
      final malformed = await HomeClient(broken.dio).fetchVenues();
      expect(malformed.isError, isTrue);
    });
  });

  group('support tickets', () {
    test('list reads items and treats a null body as empty', () async {
      final api = _Api(
        (_) => jsonResponse({
          'items': [
            {
              'id': 'ticket-1',
              'type': 'booking',
              'description': 'Slot missing',
              'status': 'open',
              'createdAt': '2026-12-04T10:00:00.000Z',
            },
          ],
        }),
      );
      addTearDown(api.close);
      final tickets = await SupportClient(api.dio).list();
      expect(api.requests.single.method, 'GET');
      expect(api.requests.single.path, 'support-tickets');
      expect(tickets.dataOrNull!.single.typeLabel, 'Booking');

      final empty = _Api((_) => jsonResponse(null));
      addTearDown(empty.close);
      final none = await SupportClient(empty.dio).list();
      expect(none.dataOrNull, isEmpty);
    });

    test('create sends type and description without a file', () async {
      final api = _Api(
        (_) => jsonResponse({
          'id': 'ticket-2',
          'type': 'payment',
          'description': 'Charged twice',
          'status': 'in_progress',
          'createdAt': '2026-12-04T10:00:00.000Z',
        }),
      );
      addTearDown(api.close);
      final result = await SupportClient(api.dio).create(
        type: 'payment',
        description: 'Charged twice',
      );
      final form = api.requests.single.data as FormData;
      expect(api.requests.single.method, 'POST');
      expect(form.files, isEmpty);
      expect(Map.fromEntries(form.fields), {
        'type': 'payment',
        'description': 'Charged twice',
      });
      expect(result.dataOrNull!.statusLabel, 'In progress');
    });
  });

  group('notifications inbox', () {
    test('page request keeps the cursor and unread count accepts count', () async {
      final api = _Api((request) {
        if (request.path.endsWith('unread-count')) {
          return jsonResponse({'count': 3});
        }
        return jsonResponse({
          'items': [
            {
              'id': 'note-1',
              'type': 'booking',
              'title': 'Confirmed',
              'body': 'See you at 6',
              'createdAt': '2026-12-04T08:00:00.000Z',
            },
          ],
          'nextCursor': 'cursor-2',
        });
      });
      addTearDown(api.close);
      final client = NotificationsClient(api.dio);
      final page = await client.fetchNotifications(cursor: 'cursor-1');
      final unread = await client.fetchUnreadCount();
      expect(api.requests.first.method, 'GET');
      expect(api.requests.first.path, 'notifications');
      expect(api.requests.first.queryParameters, {
        'limit': 30,
        'cursor': 'cursor-1',
      });
      expect(page.dataOrNull!.items.single.title, 'Confirmed');
      expect(page.dataOrNull!.nextCursor, 'cursor-2');
      expect(unread.dataOrNull, 3);
    });

    test('mark read and mark all use PATCH', () async {
      final api = _Api((_) => jsonResponse({'ok': true}));
      addTearDown(api.close);
      final client = NotificationsClient(api.dio);
      await client.markRead('note-1');
      await client.markAllRead();
      expect(api.requests.map((request) => request.method), ['PATCH', 'PATCH']);
      expect(api.requests.map((request) => request.path), [
        'notifications/note-1/read',
        'notifications/read-all',
      ]);
    });

    test('an unread payload with no count key is an error', () async {
      final api = _Api((_) => jsonResponse({'ok': true}));
      addTearDown(api.close);
      final result = await NotificationsClient(api.dio).fetchUnreadCount();
      expect(result.errorOrNull!.message, 'Unexpected response');
    });
  });
}

class _Api {
  _Api(this._respond) {
    adapter = FakeHttpAdapter(_respond);
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/'))
      ..httpClientAdapter = adapter;
  }

  final FutureOr<ResponseBody> Function(RequestOptions request) _respond;
  late final FakeHttpAdapter adapter;
  late final Dio dio;

  List<RequestOptions> get requests => adapter.requests;

  void close() => dio.close(force: true);
}
