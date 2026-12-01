import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../consts/app_colors.dart';

/// Fired when the already-selected bottom-nav tab is pressed again.
class TabReselectBus extends ChangeNotifier {
  int? tab;
  var tick = 0;

  void ping(int index) {
    tab = index;
    tick++;
    notifyListeners();
  }
}

class TabReselectScope extends InheritedNotifier<TabReselectBus> {
  const TabReselectScope({
    required TabReselectBus bus,
    required super.child,
    super.key,
  }) : super(notifier: bus);

  static TabReselectBus? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<TabReselectScope>()
        ?.notifier;
  }
}

/// Scrolls its list to the top and shows the refresh spinner when [tabIndex]
/// is pressed again. Pull-to-refresh uses the same spinner and callback.
class TabRetapRefresh extends StatefulWidget {
  const TabRetapRefresh({
    super.key,
    required this.tabIndex,
    required this.onRefresh,
    required this.builder,
    this.edgeOffset = 0,
    this.onBusy,
  });

  final int tabIndex;
  final Future<void> Function() onRefresh;
  final double edgeOffset;
  final ValueChanged<bool>? onBusy;
  final Widget Function(BuildContext context, ScrollController controller)
  builder;

  @override
  State<TabRetapRefresh> createState() => _TabRetapRefreshState();
}

class _TabRetapRefreshState extends State<TabRetapRefresh> {
  final _controller = ScrollController();
  final _indicator = GlobalKey<RefreshIndicatorState>();
  TabReselectBus? _bus;
  var _handledTick = 0;
  var _refreshing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = TabReselectScope.maybeOf(context);
    if (identical(next, _bus)) return;
    _bus?.removeListener(_onSignal);
    _bus = next;
    _handledTick = next?.tick ?? 0;
    next?.addListener(_onSignal);
  }

  void _onSignal() {
    final bus = _bus;
    if (bus == null || bus.tick == _handledTick || bus.tab != widget.tabIndex) {
      return;
    }
    _handledTick = bus.tick;
    unawaited(_onRetap());
  }

  Future<void> _onRetap() async {
    final controller = _controller;
    if (controller.hasClients && controller.offset > 1) {
      await controller.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
    if (!mounted || _refreshing) return;
    _refreshing = true;
    widget.onBusy?.call(true);
    try {
      final indicator = _indicator.currentState;
      if (indicator != null) {
        await indicator.show();
      } else {
        await widget.onRefresh();
      }
    } finally {
      _refreshing = false;
      widget.onBusy?.call(false);
    }
  }

  @override
  void dispose() {
    _bus?.removeListener(_onSignal);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      key: _indicator,
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      edgeOffset: widget.edgeOffset,
      onRefresh: widget.onRefresh,
      child: widget.builder(context, _controller),
    );
  }
}
