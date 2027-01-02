import '../../../core/services/api_result.dart';
import '../../../core/services/pagination.dart';
import '../model/shop_models.dart';
import 'shop_client.dart';

class ShopRepository {
  const ShopRepository(this._client);

  final ShopClient _client;

  Future<ApiResult<OffsetPage<ShopCard>>> shops({String? q, int page = 1}) =>
      _client.shops(q: q, page: page);

  Future<ApiResult<ShopDetail>> shop(String id) => _client.shop(id);

  Future<ApiResult<OffsetPage<ProductCard>>> products(
    String shopId, {
    int page = 1,
    String? category,
  }) => _client.products(shopId, page: page, category: category);

  Future<ApiResult<ProductDetail>> product(String id) => _client.product(id);

  Future<ApiResult<List<CartLine>>> cart() => _client.cart();

  Future<ApiResult<bool>> addItem(String productId, int qty) =>
      _client.addItem(productId, qty);

  Future<ApiResult<List<ShopOrderRow>>> checkout({
    required String fulfillment,
    required List<Map<String, String>> shops,
    required String idempotencyKey,
    String? deliveryName,
    String? deliveryPhone,
    String? deliveryAddress,
    String? deliveryCity,
  }) => _client.checkout(
    fulfillment: fulfillment,
    shops: shops,
    idempotencyKey: idempotencyKey,
    deliveryName: deliveryName,
    deliveryPhone: deliveryPhone,
    deliveryAddress: deliveryAddress,
    deliveryCity: deliveryCity,
  );

  Future<ApiResult<OffsetPage<ShopOrderRow>>> orders({int page = 1}) =>
      _client.orders(page: page);

  Future<ApiResult<bool>> cancel(String id) => _client.cancel(id);
}
