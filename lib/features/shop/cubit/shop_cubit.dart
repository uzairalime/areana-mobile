import 'package:flutter_bloc/flutter_bloc.dart';

import '../shop_rules.dart';
import 'shop_repository.dart';
import 'shop_state.dart';

class ShopCubit extends Cubit<ShopState> {
  ShopCubit(this._repository) : super(const ShopState());

  final ShopRepository _repository;

  Future<void> loadShops({String? q, bool more = false}) async {
    if (more && (state.loadingMore || !state.shopsHasMore)) return;
    final next = more ? state.shopPage + 1 : 1;
    emit(
      state.copyWith(
        loading: !more,
        loadingMore: more,
        error: more ? state.error : '',
        moreError: '',
      ),
    );
    final result = await _repository.shops(q: q, page: next);
    if (isClosed) return;
    result.when(
      success: (page) {
        emit(
          state.copyWith(
            shops: more ? [...state.shops, ...page.items] : page.items,
            shopPage: page.page,
            shopsHasMore: page.hasMore,
            loading: false,
            loadingMore: false,
          ),
        );
      },
      failure: (error) {
        emit(
          state.copyWith(
            loading: false,
            loadingMore: false,
            error: more ? state.error : error.message,
            moreError: more ? error.message : '',
          ),
        );
      },
    );
  }

  Future<void> loadShop(String id) async {
    emit(
      state.copyWith(
        loading: true,
        error: '',
        clearShop: true,
        products: const [],
        productCategory: 'all',
      ),
    );
    final detail = await _repository.shop(id);
    if (isClosed) return;
    if (detail.isError) {
      emit(state.copyWith(loading: false, error: detail.errorOrNull?.message ?? 'Shop not found'));
      return;
    }
    emit(state.copyWith(shop: detail.dataOrNull, loading: false));
    await loadProducts(id);
  }

  Future<void> loadProducts(
    String shopId, {
    bool more = false,
    String? category,
  }) async {
    if (more && (state.loadingMore || !state.productsHasMore)) return;
    final selected = category ?? state.productCategory;
    final next = more ? state.productPage + 1 : 1;
    if (more) {
      emit(state.copyWith(loadingMore: true, moreError: ''));
    } else if (category != null) {
      emit(state.copyWith(productCategory: selected, products: const []));
    }
    final result = await _repository.products(
      shopId,
      page: next,
      category: selected,
    );
    if (isClosed) return;
    result.when(
      success: (page) {
        emit(
          state.copyWith(
            products: more ? [...state.products, ...page.items] : page.items,
            productPage: page.page,
            productsHasMore: page.hasMore,
            loadingMore: false,
          ),
        );
      },
      failure: (error) {
        emit(
          state.copyWith(
            loadingMore: false,
            moreError: more ? error.message : '',
            error: more ? state.error : error.message,
          ),
        );
      },
    );
  }

  Future<void> loadProduct(String id) async {
    emit(state.copyWith(loading: true, error: '', clearProduct: true));
    final result = await _repository.product(id);
    if (isClosed) return;
    result.when(
      success: (product) => emit(state.copyWith(product: product, loading: false)),
      failure: (error) => emit(state.copyWith(loading: false, error: error.message)),
    );
  }

  Future<String?> addToCart(String productId) async {
    final result = await _repository.addItem(productId, clampShopQty(1));
    return result.errorOrNull?.message;
  }

  Future<void> loadCart() async {
    emit(state.copyWith(loading: true, error: ''));
    final result = await _repository.cart();
    if (isClosed) return;
    result.when(
      success: (items) => emit(state.copyWith(cart: items, loading: false)),
      failure: (error) => emit(state.copyWith(loading: false, error: error.message)),
    );
  }

  Future<void> checkout({
    required String fulfillment,
    required Map<String, String> payByShop,
    required String idempotencyKey,
    String? deliveryName,
    String? deliveryPhone,
    String? deliveryAddress,
    String? deliveryCity,
  }) async {
    emit(state.copyWith(loading: true, error: '', clearPlaced: true));
    final result = await _repository.checkout(
      fulfillment: fulfillment,
      shops: payByShop.entries
          .map((entry) => {'shopId': entry.key, 'payMethodId': entry.value})
          .toList(),
      idempotencyKey: idempotencyKey,
      deliveryName: deliveryName,
      deliveryPhone: deliveryPhone,
      deliveryAddress: deliveryAddress,
      deliveryCity: deliveryCity,
    );
    if (isClosed) return;
    result.when(
      success: (orders) => emit(
        state.copyWith(placed: orders, cart: const [], loading: false),
      ),
      failure: (error) => emit(state.copyWith(loading: false, error: error.message)),
    );
  }

  Future<void> loadOrders({bool more = false}) async {
    if (more && (state.loadingMore || !state.ordersHasMore)) return;
    final next = more ? state.orderPage + 1 : 1;
    emit(
      state.copyWith(
        loading: !more,
        loadingMore: more,
        error: more ? state.error : '',
        moreError: '',
      ),
    );
    final result = await _repository.orders(page: next);
    if (isClosed) return;
    result.when(
      success: (page) {
        emit(
          state.copyWith(
            orders: more ? [...state.orders, ...page.items] : page.items,
            orderPage: page.page,
            ordersHasMore: page.hasMore,
            loading: false,
            loadingMore: false,
          ),
        );
      },
      failure: (error) {
        emit(
          state.copyWith(
            loading: false,
            loadingMore: false,
            error: more ? state.error : error.message,
            moreError: more ? error.message : '',
          ),
        );
      },
    );
  }

  Future<void> cancel(String id) async {
    final result = await _repository.cancel(id);
    if (result.isSuccess) await loadOrders();
  }
}
