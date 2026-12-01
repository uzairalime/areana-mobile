import 'dart:async';

import 'package:arana360/core/widgets/tab_retap_refresh.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a second tap on the same tab scrolls up and shows refresh', (
    tester,
  ) async {
    final bus = TabReselectBus();
    final refresh = Completer<void>();
    var calls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: TabReselectScope(
          bus: bus,
          child: TabRetapRefresh(
            tabIndex: 0,
            onRefresh: () {
              calls++;
              return refresh.future;
            },
            builder: (context, controller) {
              return ListView.builder(
                controller: controller,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: 30,
                itemBuilder: (_, index) =>
                    SizedBox(height: 80, child: Text('Row $index')),
              );
            },
          ),
        ),
      ),
    );

    final list = tester.widget<ListView>(find.byType(ListView));
    list.controller!.jumpTo(480);
    await tester.pump();
    expect(list.controller!.offset, 480);

    bus.ping(1);
    await tester.pump(const Duration(milliseconds: 320));
    expect(calls, 0);
    expect(list.controller!.offset, 480);

    bus.ping(0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(list.controller!.offset, 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(calls, 1);
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);

    refresh.complete();
    await tester.pumpAndSettle();
    expect(find.byType(RefreshProgressIndicator), findsNothing);
  });
}
