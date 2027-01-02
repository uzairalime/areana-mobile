import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/media_slider/cache_image.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/pagination_loader.dart';
import '../../home/widgets/venue_card_shimmer.dart';
import '../cubit/shop_cubit.dart';
import '../cubit/shop_state.dart';
import '../model/shop_models.dart';

class ShopDetailScreen extends StatefulWidget {
  const ShopDetailScreen({super.key, required this.shopId});

  final String shopId;

  @override
  State<ShopDetailScreen> createState() => _ShopDetailScreenState();
}

class _ShopDetailScreenState extends State<ShopDetailScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ShopCubit>().loadShop(widget.shopId);
  }

  Map<String, List<ProductCard>> _grouped(List<ProductCard> products) {
    final groups = <String, List<ProductCard>>{};
    for (final item in products) {
      final key = (item.categoryName ?? '').trim().isEmpty
          ? 'Other'
          : item.categoryName!.trim();
      groups.putIfAbsent(key, () => []).add(item);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shop'),
        actions: [
          IconButton(
            onPressed: () => context.push(AppRoutes.shopCart),
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),
      body: BlocBuilder<ShopCubit, ShopState>(
        builder: (context, state) {
          if (state.loading && state.shop == null) {
            return const SingleChildScrollView(child: VenueCardShimmerList());
          }
          if (state.error.isNotEmpty && state.shop == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.error, style: const TextStyle(color: AppColors.error)),
                  TextButton(
                    onPressed: () => context.read<ShopCubit>().loadShop(widget.shopId),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          final shop = state.shop;
          if (shop == null) return const SizedBox.shrink();
          final grouped = state.productCategory == 'all'
              ? _grouped(state.products)
              : <String, List<ProductCard>>{'': state.products};
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(shop.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text('${shop.city} · ${shop.address}'),
              const SizedBox(height: 8),
              Text(shop.description),
              const SizedBox(height: 16),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _CategoryChip(
                      label: 'All',
                      selected: state.productCategory == 'all',
                      onTap: () => context.read<ShopCubit>().loadProducts(
                        widget.shopId,
                        category: 'all',
                      ),
                    ),
                    ...shop.categories.map(
                      (item) => _CategoryChip(
                        label: item.name,
                        selected: state.productCategory == item.slug,
                        onTap: () => context.read<ShopCubit>().loadProducts(
                          widget.shopId,
                          category: item.slug,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (state.products.isEmpty)
                const Text('This shop has nothing listed yet.')
              else
                ...grouped.entries.expand((entry) {
                  return [
                    if (entry.key.isNotEmpty) ...[
                      Text(
                        entry.key,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                    ],
                    ...entry.value.map(
                      (item) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: _ProductThumb(url: item.image),
                          title: Text(item.name),
                          subtitle: Text(
                            item.inStock ? 'Rs ${item.pricePkr}' : 'Out of stock',
                          ),
                          onTap: () => context.push('${AppRoutes.shopProduct}/${item.id}'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ];
                }),
              if (state.moreError.isNotEmpty)
                Text(state.moreError, style: const TextStyle(color: AppColors.error)),
              if (state.productsHasMore)
                PaginationLoader(
                  pageKey: state.productPage,
                  onLoadMore: () =>
                      context.read<ShopCubit>().loadProducts(widget.shopId, more: true),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _ProductThumb extends StatelessWidget {
  const _ProductThumb({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final src = url?.trim() ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 48,
        height: 48,
        child: src.isEmpty
            ? const ColoredBox(
                color: AppColors.primarySoft,
                child: Icon(Icons.shopping_bag_outlined, color: AppColors.primary),
              )
            : CacheImage(url: src, width: 48, height: 48, memCacheWidth: 120),
      ),
    );
  }
}
