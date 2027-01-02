import 'package:arana360/core/theme/app_theme.dart';
import 'package:arana360/features/shop/model/shop_models.dart';
import 'package:arana360/features/shop/widgets/shop_list_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shop card shows name and city, then opens', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ShopListCard(
            shop: const ShopCard(id: 's1', name: 'Kit Shop', city: 'Lahore'),
            onOpen: () => opened++,
          ),
        ),
      ),
    );

    expect(find.text('Kit Shop'), findsOneWidget);
    expect(find.text('Lahore'), findsOneWidget);
    expect(find.byIcon(Icons.storefront_rounded), findsOneWidget);

    await tester.tap(find.text('Kit Shop'));
    await tester.pump();
    expect(opened, 1);
  });

  testWidgets('sports shop entry card opens the catalog', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: SportsShopEntryCard(onOpen: () => opened++)),
      ),
    );

    expect(find.text('Sports shop'), findsOneWidget);
    expect(
      find.text('Gear from local shops. You pay the shop.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Sports shop'));
    await tester.pump();
    expect(opened, 1);
  });
}
