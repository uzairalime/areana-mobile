import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/pagination_loader.dart';
import '../../home/widgets/venue_card_shimmer.dart';
import '../cubit/shop_cubit.dart';
import '../cubit/shop_state.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shop')),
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
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(shop.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text('${shop.city} · ${shop.address}'),
              const SizedBox(height: 8),
              Text(shop.description),
              const SizedBox(height: 16),
              if (state.products.isEmpty)
                const Text('This shop has nothing listed yet.')
              else
                ...state.products.map(
                  (item) => ListTile(
                    title: Text(item.name),
                    subtitle: Text(item.inStock ? 'Rs ${item.pricePkr}' : 'Out of stock'),
                    onTap: () => context.push('${AppRoutes.shopProduct}/${item.id}'),
                  ),
                ),
              if (state.moreError.isNotEmpty)
                Text(state.moreError, style: const TextStyle(color: AppColors.error)),
              if (state.productsHasMore)
                PaginationLoader(
                  pageKey: state.productPage,
                  onLoadMore: () => context.read<ShopCubit>().loadProducts(widget.shopId, more: true),
                ),
            ],
          );
        },
      ),
    );
  }
}
