import 'package:arana360/core/consts/app_colors.dart';
import 'package:arana360/core/services/api_result.dart';
import 'package:arana360/core/widgets/primary_button.dart';
import 'package:arana360/features/shop/cubit/shop_client.dart';
import 'package:arana360/features/shop/cubit/shop_cubit.dart';
import 'package:arana360/features/shop/cubit/shop_repository.dart';
import 'package:arana360/features/shop/model/shop_models.dart';
import 'package:arana360/features/shop/screen/product_screen.dart';
import 'package:arana360/features/shop/shop_rules.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('parses a shop card and treats missing stock as unavailable', () {
    final card = ShopCard.fromJson({
      'id': 's1',
      'name': 'Kit Shop',
      'city': 'Lahore',
    });
    final product = ProductCard.fromJson({'id': 'p1', 'name': 'Ball', 'pricePkr': 1500});
    expect(card.city, 'Lahore');
    expect(product.inStock, isFalse);
    expect(product.pricePkr, 1500);
  });

  test('clamps cart quantity and hides a shop outside its free window', () {
    expect(clampShopQty(0), 1);
    expect(clampShopQty(120), 99);
    final now = DateTime.utc(2026, 6, 1);
    expect(
      shopVisible(
        ownerStatus: 'active',
        published: true,
        freeUntil: DateTime.utc(2026, 7, 1),
        now: now,
      ),
      isTrue,
    );
    expect(
      shopVisible(
        ownerStatus: 'active',
        published: true,
        freeUntil: now,
        now: now,
      ),
      isFalse,
    );
    expect(productInStock(0), isFalse);
    expect(productInStock(2), isTrue);
  });

  testWidgets('out of stock item cannot be added', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        ),
        home: BlocProvider(
          create: (_) => ShopCubit(_OutOfStockRepo()),
          child: const ProductScreen(productId: 'p1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Out of stock'), findsWidgets);
    final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(button.onPressed, isNull);
  });
}

class _OutOfStockRepo extends ShopRepository {
  _OutOfStockRepo() : super(ShopClient(Dio()));

  @override
  Future<ApiResult<ProductDetail>> product(String id) async {
    return const ApiSuccess(
      ProductDetail(
        id: 'p1',
        shopName: 'Kit Shop',
        name: 'Ball',
        description: 'Match ball',
        pricePkr: 1500,
        inStock: false,
      ),
    );
  }
}
