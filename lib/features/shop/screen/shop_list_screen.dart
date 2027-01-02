import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/pagination_loader.dart';
import '../cubit/shop_cubit.dart';
import '../cubit/shop_state.dart';
import '../widgets/shop_list_card.dart';
import '../widgets/shop_list_card_shimmer.dart';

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

  void _search([String? value]) {
    context.read<ShopCubit>().loadShops(q: (value ?? _query.text).trim());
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
            return const Padding(
              padding: EdgeInsets.all(AppSizes.pagePadding),
              child: SingleChildScrollView(child: ShopListCardShimmerList()),
            );
          }
          if (state.error.isNotEmpty && state.shops.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.error,
                    style: const TextStyle(color: AppColors.error),
                  ),
                  TextButton(onPressed: _search, child: const Text('Retry')),
                ],
              ),
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding,
                  8,
                  AppSizes.pagePadding,
                  12,
                ),
                child: SizedBox(
                  height: AppSizes.searchHeight,
                  child: TextField(
                    controller: _query,
                    textInputAction: .search,
                    onSubmitted: _search,
                    style: context.textTheme.titleSmall?.copyWith(fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Search shops',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      suffixIcon: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _query,
                        builder: (context, value, _) {
                          if (value.text.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return IconButton(
                            onPressed: () {
                              _query.clear();
                              _search('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          );
                        },
                      ),
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        borderSide: const BorderSide(color: AppColors.outline),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        borderSide: const BorderSide(color: AppColors.outline),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: state.shops.isEmpty
                    ? _EmptyShops(searching: _query.text.trim().isNotEmpty)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(
                          AppSizes.pagePadding,
                          0,
                          AppSizes.pagePadding,
                          AppSizes.pagePadding,
                        ),
                        itemCount:
                            state.shops.length + (state.shopsHasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= state.shops.length) {
                            return PaginationLoader(
                              pageKey: state.shopPage,
                              errorMessage: state.moreError,
                              onLoadMore: () => context
                                  .read<ShopCubit>()
                                  .loadShops(q: _query.text, more: true),
                            );
                          }
                          final shop = state.shops[index];
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom:
                                  index == state.shops.length - 1 &&
                                      !state.shopsHasMore
                                  ? 0
                                  : AppSizes.spaceMd,
                            ),
                            child: ShopListCard(
                              shop: shop,
                              onOpen: () =>
                                  context.push('${AppRoutes.shop}/${shop.id}'),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyShops extends StatelessWidget {
  const _EmptyShops({required this.searching});

  final bool searching;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const SizedBox(
                width: 64,
                height: 64,
                child: Icon(
                  Icons.storefront_outlined,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
            ),
            16.h,
            Text(
              searching
                  ? 'No shops match that search.'
                  : 'No shops are open in your area yet.',
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
