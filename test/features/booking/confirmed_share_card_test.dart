import 'package:arana360/features/booking/model/areana_booking.dart';
import 'package:arana360/features/booking/widgets/confirmed_share_card.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> clipboard;

  setUp(() {
    clipboard = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          clipboard.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('tapping the share code copies it', (tester) async {
    var created = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConfirmedShareCard(
            shareCode: 'SQUAD42',
            venueName: 'Arena One',
            createShare: () async {
              created++;
              return const ShareResult(
                shareCode: 'SQUAD42',
                joinUrl: '/join/SQUAD42',
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('SQUAD42'));
    await tester.pump();

    expect(created, 0);
    expect(
      clipboard.where((call) => call.method == 'Clipboard.setData'),
      isNotEmpty,
    );
    expect(
      clipboard
          .lastWhere((call) => call.method == 'Clipboard.setData')
          .arguments['text'],
      'SQUAD42',
    );
    expect(find.text('Share code copied'), findsOneWidget);
  });

  testWidgets('tapping the card creates a share link', (tester) async {
    var created = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConfirmedShareCard(
            shareCode: 'SQUAD42',
            venueName: 'Arena One',
            createShare: () async {
              created++;
              return const ShareResult(
                shareCode: 'SQUAD42',
                joinUrl: '/join/SQUAD42',
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Share with your squad'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(created, 1);
  });
}
