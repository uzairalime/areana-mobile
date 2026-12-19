import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/locator.dart';
import '../../../core/services/session_store.dart';
import '../../../core/widgets/primary_button.dart';
import '../../home/widgets/venue_card_shimmer.dart';
import '../cubit/shop_cubit.dart';
import '../cubit/shop_state.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.productId});

  final String productId;

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    context.read<ShopCubit>().loadProduct(widget.productId);
  }

  Future<void> _add() async {
    if (!getIt<SessionStore>().isAuthenticated) {
      context.push('${AppRoutes.auth}?next=${AppRoutes.shopProduct}/${widget.productId}');
      return;
    }
    final message = await context.read<ShopCubit>().addToCart(widget.productId);
    if (!mounted) return;
    if (message != null) {
      setState(() => _error = message);
      return;
    }
    context.push(AppRoutes.shopCart);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Item')),
      body: BlocBuilder<ShopCubit, ShopState>(
        builder: (context, state) {
          if (state.loading && state.product == null) {
            return const SingleChildScrollView(child: VenueCardShimmerList());
          }
          final product = state.product;
          if (product == null) {
            return Center(
              child: Text(state.error.isEmpty ? 'Item unavailable' : state.error),
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(product.shopName, style: const TextStyle(color: AppColors.textSecondary)),
                    Text(product.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(product.description),
                    const SizedBox(height: 12),
                    Text(
                      'Rs ${product.pricePkr}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    if (!product.inStock)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Out of stock',
                          style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700),
                        ),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(_error!, style: const TextStyle(color: AppColors.error)),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: PrimaryButton(
                  label: product.inStock ? 'Add to cart' : 'Out of stock',
                  onPressed: product.inStock ? _add : null,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
