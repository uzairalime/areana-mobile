import 'package:arana360/core/widgets/labels_builder.dart';
import 'package:arana360/features/bookings/model/booking_filter_tab.dart';
import 'package:arana360/features/explore/model/explore_models.dart';
import 'package:arana360/features/explore/widgets/explore_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('explore search closes and the same tab pill stays', (
    tester,
  ) async {
    final shrink = ValueNotifier<double>(0);
    addTearDown(shrink.dispose);
    var tab = ExplorePageTab.venues;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Stack(
                children: [
                  CustomScrollView(
                    slivers: [
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: ExploreChromeDelegate(
                          onShrink: (value) => shrink.value = value,
                        ),
                      ),
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, _) => const SizedBox(height: 80),
                          childCount: 30,
                        ),
                      ),
                    ],
                  ),
                  ValueListenableBuilder<double>(
                    valueListenable: shrink,
                    builder: (context, offset, _) {
                      return ExplorePinnedChrome(
                        shrinkOffset: offset,
                        search: const ExploreSearchCriteria(),
                        pageTab: tab,
                        onSearchTap: () {},
                        onFilterTap: () {},
                        onPageTabChanged: (value) =>
                            setState(() => tab = value),
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Search city, area or arena'), findsOneWidget);
    expect(find.text('Venues'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('explore-search-clip'))).height,
      ExploreChromeMetrics.searchBlock,
    );

    final start = tester.getTopLeft(find.byKey(const Key('tab-indicator'))).dx;
    await tester.tap(find.text('Map'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    final mid = tester.getTopLeft(find.byKey(const Key('tab-indicator'))).dx;
    expect(mid, greaterThan(start + 4));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const Key('tab-indicator'))).dx,
      greaterThanOrEqualTo(mid),
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const Key('explore-search-clip'))).height,
      0,
    );
    expect(find.text('Venues'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('booking tabs use the same sliding pill', (tester) async {
    var tab = BookingFilterTab.upcoming;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return BuildLabels<BookingFilterTab>(
                expanded: true,
                labels: BookingFilterTab.values,
                label: tab,
                textOf: (value) => value.label,
                onChange: (value) => setState(() => tab = value),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final start = tester.getTopLeft(find.byKey(const Key('tab-indicator'))).dx;
    await tester.tap(find.text('Past'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    final mid = tester.getTopLeft(find.byKey(const Key('tab-indicator'))).dx;
    expect(mid, greaterThan(start + 4));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
