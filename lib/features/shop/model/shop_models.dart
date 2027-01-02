class ShopCard {
  const ShopCard({
    required this.id,
    required this.name,
    required this.city,
    this.cover,
  });

  factory ShopCard.fromJson(Map<String, dynamic> json) => ShopCard(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    city: json['city']?.toString() ?? '',
    cover: json['cover']?.toString(),
  );

  final String id;
  final String name;
  final String city;
  final String? cover;
}

class PayMethod {
  const PayMethod({required this.id, required this.label});

  factory PayMethod.fromJson(Map<String, dynamic> json) => PayMethod(
    id: json['id']?.toString() ?? '',
    label: json['label']?.toString() ?? '',
  );

  final String id;
  final String label;
}

class ShopCategoryChip {
  const ShopCategoryChip({
    required this.id,
    required this.name,
    required this.slug,
  });

  factory ShopCategoryChip.fromJson(Map<String, dynamic> json) =>
      ShopCategoryChip(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        slug: json['slug']?.toString() ?? json['id']?.toString() ?? '',
      );

  final String id;
  final String name;
  final String slug;
}

class ShopDetail {
  const ShopDetail({
    required this.id,
    required this.name,
    required this.description,
    required this.city,
    required this.address,
    required this.payMethods,
    this.categories = const [],
    this.cover,
  });

  factory ShopDetail.fromJson(Map<String, dynamic> json) {
    final methods = json['payMethods'];
    final categories = json['categories'];
    return ShopDetail(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      cover: json['cover']?.toString(),
      payMethods: methods is List
          ? methods
                .whereType<Map>()
                .map((row) => PayMethod.fromJson(Map<String, dynamic>.from(row)))
                .toList()
          : const [],
      categories: categories is List
          ? categories
                .whereType<Map>()
                .map(
                  (row) =>
                      ShopCategoryChip.fromJson(Map<String, dynamic>.from(row)),
                )
                .toList()
          : const [],
    );
  }

  final String id;
  final String name;
  final String description;
  final String city;
  final String address;
  final String? cover;
  final List<PayMethod> payMethods;
  final List<ShopCategoryChip> categories;
}

class ProductCard {
  const ProductCard({
    required this.id,
    required this.name,
    required this.pricePkr,
    required this.inStock,
    this.categoryName,
    this.image,
  });

  factory ProductCard.fromJson(Map<String, dynamic> json) => ProductCard(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    pricePkr: (json['pricePkr'] as num?)?.toInt() ?? 0,
    inStock: json['inStock'] == true,
    categoryName: json['categoryName']?.toString(),
    image: (json['image'] ?? json['cover'])?.toString(),
  );

  final String id;
  final String name;
  final int pricePkr;
  final bool inStock;
  final String? categoryName;
  final String? image;
}

class ProductDetail {
  const ProductDetail({
    required this.id,
    required this.shopName,
    required this.name,
    required this.description,
    required this.pricePkr,
    required this.inStock,
  });

  factory ProductDetail.fromJson(Map<String, dynamic> json) => ProductDetail(
    id: json['id']?.toString() ?? '',
    shopName: json['shopName']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    pricePkr: (json['pricePkr'] as num?)?.toInt() ?? 0,
    inStock: json['inStock'] == true,
  );

  final String id;
  final String shopName;
  final String name;
  final String description;
  final int pricePkr;
  final bool inStock;
}

class CartLine {
  const CartLine({
    required this.productId,
    required this.shopId,
    required this.shopName,
    required this.name,
    required this.pricePkr,
    required this.qty,
    required this.inStock,
  });

  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(
    productId: json['productId']?.toString() ?? '',
    shopId: json['shopId']?.toString() ?? '',
    shopName: json['shopName']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    pricePkr: (json['pricePkr'] as num?)?.toInt() ?? 0,
    qty: (json['qty'] as num?)?.toInt() ?? 1,
    inStock: json['inStock'] == true,
  );

  final String productId;
  final String shopId;
  final String shopName;
  final String name;
  final int pricePkr;
  final int qty;
  final bool inStock;
}

class ShopOrderRow {
  const ShopOrderRow({
    required this.id,
    required this.code,
    required this.status,
    required this.subtotal,
    required this.shopName,
    required this.payMethodInstructions,
  });

  factory ShopOrderRow.fromJson(Map<String, dynamic> json) => ShopOrderRow(
    id: json['id']?.toString() ?? '',
    code: json['code']?.toString() ?? '',
    status: json['status']?.toString() ?? '',
    subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
    shopName: json['shopName']?.toString() ?? '',
    payMethodInstructions: json['payMethodInstructions']?.toString() ?? '',
  );

  final String id;
  final String code;
  final String status;
  final int subtotal;
  final String shopName;
  final String payMethodInstructions;
}
