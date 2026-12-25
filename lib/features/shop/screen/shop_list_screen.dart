import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/pagination_loader.dart';
import '../../home/widgets/venue_card_shimmer.dart';
import '../cubit/shop_cubit.dart';
import '../cubit/shop_state.dart';

class ShopListScreen extends StatefulWidget {
  const ShopListScreen({super.key});

  @override
  State<ShopListScreen> createState() => _ShopListScreenState();
}

class _ShopListScreenState extends State<ShopListScreen> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<ShopCubit>().loadShops();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sports shop'),
        actions: [
          IconButton(
            onPressed: () => context.push(AppRoutes.shopCart),
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),
      body: BlocBuilder<ShopCubit, ShopState>(
        builder: (context, state) {
          if (state.loading && state.shops.isEmpty) {
            return const SingleChildScrollView(child: VenueCardShimmerList());
          }
          if (state.error.isNotEmpty && state.shops.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.error, style: const TextStyle(color: AppColors.error)),
                  TextButton(
                    onPressed: () => context.read<ShopCubit>().loadShops(q: _query.text),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            children: [
              TextField(
                controller: _query,
                decoration: const InputDecoration(hintText: 'Search shops'),
                onSubmitted: (value) => context.read<ShopCubit>().loadShops(q: value),
              ),
              const SizedBox(height: 12),
              if (state.shops.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 48),
                  child: Text(
                    _query.text.trim().isEmpty
                        ? 'No shops are open in your area yet.'
                        : 'No shops match that search.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ...state.shops.map(
                  (shop) => ListTile(
                    title: Text(shop.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(shop.city),
                    onTap: () => context.push('${AppRoutes.shop}/${shop.id}'),
                  ),
                ),
              if (state.shopsHasMore)
                PaginationLoader(
                  pageKey: state.shopPage,
                  errorMessage: state.moreError,
                  onLoadMore: () => context.read<ShopCubit>().loadShops(q: _query.text, more: true),
                ),
            ],
          );
        },
      ),
    );
  }
}
