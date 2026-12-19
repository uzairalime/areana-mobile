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
import '../model/shop_models.dart';

class ShopCartScreen extends StatefulWidget {
  const ShopCartScreen({super.key});

  @override
  State<ShopCartScreen> createState() => _ShopCartScreenState();
}

class _ShopCartScreenState extends State<ShopCartScreen> {
  String _fulfillment = 'pickup';
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _pay = <String, String>{};
  final _methods = <String, List<PayMethod>>{};
  String? _key;

  @override
  void initState() {
    super.initState();
    if (!getIt<SessionStore>().isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('${AppRoutes.auth}?next=${AppRoutes.shopCart}');
      });
      return;
    }
    _load();
  }

  Future<void> _load() async {
    final cubit = context.read<ShopCubit>();
    await cubit.loadCart();
    if (!mounted) return;
    final shops = cubit.state.cart.map((line) => line.shopId).toSet();
    for (final shopId in shops) {
      await cubit.loadShop(shopId);
      if (!mounted) return;
      final shop = cubit.state.shop;
      if (shop != null) _methods[shopId] = shop.payMethods;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: BlocBuilder<ShopCubit, ShopState>(
        builder: (context, state) {
          if (state.placed.isNotEmpty) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Order placed. Pay the shop directly.', style: TextStyle(fontWeight: FontWeight.w800)),
                ...state.placed.map(
                  (order) => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('${order.code} — ${order.payMethodInstructions}'),
                  ),
                ),
                TextButton(onPressed: () => context.push(AppRoutes.shopOrders), child: const Text('View orders')),
              ],
            );
          }
          if (state.loading && state.cart.isEmpty) {
            return const SingleChildScrollView(child: VenueCardShimmerList());
          }
          if (state.error.isNotEmpty && state.cart.isEmpty) {
            return Center(child: Text(state.error, style: const TextStyle(color: AppColors.error)));
          }
          if (state.cart.isEmpty) {
            return const Center(child: Text('Cart is empty'));
          }
          final shopIds = state.cart.map((line) => line.shopId).toSet();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ...state.cart.map(
                (line) => ListTile(
                  title: Text(line.name),
                  subtitle: Text('${line.shopName} · Rs ${line.pricePkr} × ${line.qty}${line.inStock ? '' : ' · Out of stock'}'),
                ),
              ),
              for (final shopId in shopIds)
                DropdownButtonFormField<String>(
                  initialValue: _pay[shopId],
                  decoration: InputDecoration(labelText: 'Pay ${state.cart.firstWhere((line) => line.shopId == shopId).shopName}'),
                  items: [
                    for (final method in _methods[shopId] ?? const <PayMethod>[])
                      DropdownMenuItem(value: method.id, child: Text(method.label)),
                  ],
                  onChanged: (value) => setState(() => _pay[shopId] = value ?? ''),
                ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'pickup', label: Text('Pickup')),
                  ButtonSegment(value: 'delivery', label: Text('Delivery')),
                ],
                selected: {_fulfillment},
                onSelectionChanged: (value) => setState(() => _fulfillment = value.first),
              ),
              if (_fulfillment == 'delivery') ...[
                TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
                TextField(controller: _phone, decoration: const InputDecoration(labelText: 'Phone')),
                TextField(controller: _address, decoration: const InputDecoration(labelText: 'Address')),
                TextField(controller: _city, decoration: const InputDecoration(labelText: 'City')),
              ],
              if (state.error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(state.error, style: const TextStyle(color: AppColors.error)),
                ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Place order',
                loading: state.loading,
                onPressed: state.cart.any((line) => !line.inStock)
                    ? null
                    : () {
                        _key ??= DateTime.now().microsecondsSinceEpoch.toString();
                        context.read<ShopCubit>().checkout(
                          fulfillment: _fulfillment,
                          payByShop: Map<String, String>.from(_pay),
                          idempotencyKey: _key!,
                          deliveryName: _name.text,
                          deliveryPhone: _phone.text,
                          deliveryAddress: _address.text,
                          deliveryCity: _city.text,
                        );
                      },
              ),
            ],
          );
        },
      ),
    );
  }
}
