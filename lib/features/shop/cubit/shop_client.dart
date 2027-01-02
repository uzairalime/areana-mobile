import 'package:dio/dio.dart';

import '../../../core/consts/api_endpoints.dart';
import '../../../core/services/api_result.dart';
import '../../../core/services/pagination.dart';
import '../model/shop_models.dart';

class ShopClient {
  const ShopClient(this._dio);

  final Dio _dio;

  Future<ApiResult<OffsetPage<ShopCard>>> shops({
    String? q,
    int page = 1,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.shops,
        queryParameters: {
          if (q != null && q.isNotEmpty) 'q': q,
          'page': page,
          'limit': 12,
        },
      );
      return ApiSuccess(
        parseOffsetPage(response.data, ShopCard.fromJson),
        statusCode: response.statusCode,
      );
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }

  Future<ApiResult<ShopDetail>> shop(String id) async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.shop(id));
      final data = response.data;
      if (data is! Map) return const ApiError(message: 'Shop not found');
      return ApiSuccess(
        ShopDetail.fromJson(Map<String, dynamic>.from(data)),
        statusCode: response.statusCode,
      );
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }

  Future<ApiResult<OffsetPage<ProductCard>>> products(
    String shopId, {
    int page = 1,
    String? category,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.shopProducts(shopId),
        queryParameters: {
          'page': page,
          'limit': 24,
          if (category != null && category.isNotEmpty && category != 'all')
            'category': category,
        },
      );
      return ApiSuccess(
        parseOffsetPage(response.data, ProductCard.fromJson),
        statusCode: response.statusCode,
      );
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }

  Future<ApiResult<ProductDetail>> product(String id) async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.product(id));
      final data = response.data;
      if (data is! Map) return const ApiError(message: 'Item not found');
      return ApiSuccess(
        ProductDetail.fromJson(Map<String, dynamic>.from(data)),
        statusCode: response.statusCode,
      );
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }

  Future<ApiResult<List<CartLine>>> cart() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.cart);
      final data = response.data;
      final raw = data is Map ? data['items'] : null;
      final items = raw is List
          ? raw
                .whereType<Map>()
                .map((row) => CartLine.fromJson(Map<String, dynamic>.from(row)))
                .toList()
          : <CartLine>[];
      return ApiSuccess(items, statusCode: response.statusCode);
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }

  Future<ApiResult<bool>> addItem(String productId, int qty) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.cartItems,
        data: {'productId': productId, 'qty': qty},
      );
      return ApiSuccess(true, statusCode: response.statusCode);
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }

  Future<ApiResult<List<ShopOrderRow>>> checkout({
    required String fulfillment,
    required List<Map<String, String>> shops,
    required String idempotencyKey,
    String? deliveryName,
    String? deliveryPhone,
    String? deliveryAddress,
    String? deliveryCity,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.orders,
        data: {
          'fulfillment': fulfillment,
          'shops': shops,
          'deliveryName': ?deliveryName,
          'deliveryPhone': ?deliveryPhone,
          'deliveryAddress': ?deliveryAddress,
          'deliveryCity': ?deliveryCity,
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );
      final data = response.data;
      final raw = data is Map ? data['orders'] : null;
      final orders = raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (row) => ShopOrderRow.fromJson(Map<String, dynamic>.from(row)),
                )
                .toList()
          : <ShopOrderRow>[];
      return ApiSuccess(orders, statusCode: response.statusCode);
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }

  Future<ApiResult<OffsetPage<ShopOrderRow>>> orders({int page = 1}) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.ordersMine,
        queryParameters: {'page': page, 'limit': 20},
      );
      return ApiSuccess(
        parseOffsetPage(response.data, ShopOrderRow.fromJson),
        statusCode: response.statusCode,
      );
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }

  Future<ApiResult<bool>> cancel(String id) async {
    try {
      final response = await _dio.post<dynamic>(ApiEndpoints.orderCancel(id));
      return ApiSuccess(true, statusCode: response.statusCode);
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }
}
