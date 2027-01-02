import '../model/shop_models.dart';

class ShopState {
  const ShopState({
    this.shops = const [],
    this.shopPage = 1,
    this.shopsHasMore = false,
    this.products = const [],
    this.productPage = 1,
    this.productsHasMore = false,
    this.productCategory = 'all',
    this.orders = const [],
    this.orderPage = 1,
    this.ordersHasMore = false,
    this.cart = const [],
    this.shop,
    this.product,
    this.placed = const [],
    this.loading = false,
    this.loadingMore = false,
    this.error = '',
    this.moreError = '',
  });

  final List<ShopCard> shops;
  final int shopPage;
  final bool shopsHasMore;
  final List<ProductCard> products;
  final int productPage;
  final bool productsHasMore;
  final String productCategory;
  final List<ShopOrderRow> orders;
  final int orderPage;
  final bool ordersHasMore;
  final List<CartLine> cart;
  final ShopDetail? shop;
  final ProductDetail? product;
  final List<ShopOrderRow> placed;
  final bool loading;
  final bool loadingMore;
  final String error;
  final String moreError;

  ShopState copyWith({
    List<ShopCard>? shops,
    int? shopPage,
    bool? shopsHasMore,
    List<ProductCard>? products,
    int? productPage,
    bool? productsHasMore,
    String? productCategory,
    List<ShopOrderRow>? orders,
    int? orderPage,
    bool? ordersHasMore,
    List<CartLine>? cart,
    ShopDetail? shop,
    ProductDetail? product,
    List<ShopOrderRow>? placed,
    bool? loading,
    bool? loadingMore,
    String? error,
    String? moreError,
    bool clearShop = false,
    bool clearProduct = false,
    bool clearPlaced = false,
  }) {
    return ShopState(
      shops: shops ?? this.shops,
      shopPage: shopPage ?? this.shopPage,
      shopsHasMore: shopsHasMore ?? this.shopsHasMore,
      products: products ?? this.products,
      productPage: productPage ?? this.productPage,
      productsHasMore: productsHasMore ?? this.productsHasMore,
      productCategory: productCategory ?? this.productCategory,
      orders: orders ?? this.orders,
      orderPage: orderPage ?? this.orderPage,
      ordersHasMore: ordersHasMore ?? this.ordersHasMore,
      cart: cart ?? this.cart,
      shop: clearShop ? null : shop ?? this.shop,
      product: clearProduct ? null : product ?? this.product,
      placed: clearPlaced ? const [] : placed ?? this.placed,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      error: error ?? this.error,
      moreError: moreError ?? this.moreError,
    );
  }
}
