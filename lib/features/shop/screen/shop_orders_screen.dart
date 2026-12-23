import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/locator.dart';
import '../../../core/services/session_store.dart';
import '../../../core/widgets/pagination_loader.dart';
import '../../home/widgets/venue_card_shimmer.dart';
import '../cubit/shop_cubit.dart';
import '../cubit/shop_state.dart';

class ShopOrdersScreen extends StatefulWidget {
  const ShopOrdersScreen({super.key});

  @override
  State<ShopOrdersScreen> createState() => _ShopOrdersScreenState();
}

class _ShopOrdersScreenState extends State<ShopOrdersScreen> {
  @override
  void initState() {
    super.initState();
    if (!getIt<SessionStore>().isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('${AppRoutes.auth}?next=${AppRoutes.shopOrders}');
      });
      return;
    }
    context.read<ShopCubit>().loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shop orders')),
      body: BlocBuilder<ShopCubit, ShopState>(
        builder: (context, state) {
          if (state.loading && state.orders.isEmpty) {
            return const SingleChildScrollView(child: VenueCardShimmerList());
          }
          if (state.error.isNotEmpty && state.orders.isEmpty) {
            return Center(
              child: TextButton(
                onPressed: () => context.read<ShopCubit>().loadOrders(),
                child: Text(state.error),
              ),
            );
          }
          if (state.orders.isEmpty) return const Center(child: Text('No orders yet'));
          return ListView(
            children: [
              ...state.orders.map(
                (order) => ListTile(
                  title: Text('${order.code} · ${order.status}'),
                  subtitle: Text('${order.shopName}\n${order.payMethodInstructions}'),
                  isThreeLine: true,
                  trailing: order.status == 'placed'
                      ? TextButton(
                          onPressed: () => context.read<ShopCubit>().cancel(order.id),
                          child: const Text('Cancel'),
                        )
                      : Text('Rs ${order.subtotal}'),
                ),
              ),
              if (state.moreError.isNotEmpty)
                Text(state.moreError, style: const TextStyle(color: AppColors.error)),
              if (state.ordersHasMore)
                PaginationLoader(
                  pageKey: state.orderPage,
                  onLoadMore: () => context.read<ShopCubit>().loadOrders(more: true),
                ),
            ],
          );
        },
      ),
    );
  }
}
