import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../features/home/model/sport_game.dart';
import '../../features/home/model/venue.dart';
import '../config/app_config.dart';
import '../consts/app_colors.dart';
import '../l10n/app_copy.dart';
import '../consts/app_sizes.dart';
import '../extensions/extensions.dart';
import '../utils/app_haptics.dart';
import '../utils/map_directions.dart';
import '../utils/venue_map_clustering.dart';
import 'app_button.dart';

/// Shared OSM map used by Explore and venue detail.
class VenueMapView extends StatefulWidget {
  const VenueMapView({
    super.key,
    required this.venues,
    this.onVenueTap,
    this.showControls = true,
    this.interactive = true,
    this.openDirectionsOnTap = false,
    this.enableClustering = false,
    this.initialZoom,
    this.zoomOut = 0,
    this.initialCenter,
    this.focus,
    this.cameraFitNonce = 0,
    this.onViewportChanged,
    this.borderRadius,
    this.controlsTop = 12,
    this.selectedVenueId,
    this.onBackgroundTap,
    this.resolveMyLocation,
  });

  final List<Venue> venues;
  final ValueChanged<Venue>? onVenueTap;
  final bool showControls;

  /// When false, pan / pinch / scroll are locked (preview maps).
  final bool interactive;

  /// Full-map tap opens external directions to the primary venue.
  final bool openDirectionsOnTap;

  /// Grid-cluster markers and cap at [VenueMapClustering.maxMarkers].
  final bool enableClustering;
  final double? initialZoom;

  /// Subtracted from the fitted default zoom. Explore uses this so the
  /// first camera is a little wider than a tight venue cluster.
  final double zoomOut;
  final LatLng? initialCenter;
  final LatLng? focus;
  final int cameraFitNonce;
  final ValueChanged<MapViewport>? onViewportChanged;
  final BorderRadius? borderRadius;
  final double controlsTop;
  final String? selectedVenueId;
  final VoidCallback? onBackgroundTap;
  final Future<LatLng?> Function()? resolveMyLocation;

  @override
  State<VenueMapView> createState() => _VenueMapViewState();
}

class _VenueMapViewState extends State<VenueMapView> {
  final _mapController = MapController();

  static const _fallback = LatLng(24.8607, 67.0011);

  late double _zoom;
  LatLngBounds? _visibleBounds;
  List<Venue>? _mappedCache;
  List<Venue> _mapped = const [];
  var _locating = false;

  @override
  void initState() {
    super.initState();
    _mapped = _resolveMapped();
    _zoom = _fitZoom;
  }

  List<Venue> _resolveMapped() {
    final source = widget.venues;
    // Fast path only when the same instance is passed again.
    if (identical(source, _mappedCache) && _mapped.isNotEmpty) {
      return _mapped;
    }
    _mappedCache = source;
    return [
      for (final v in source)
        if (v.hasCoordinates) v,
    ];
  }

  LatLng get _venuesCenter {
    final venues = _mapped;
    if (venues.isEmpty) return _fallback;
    if (venues.length == 1) {
      return LatLng(venues.first.latitude, venues.first.longitude);
    }
    var lat = 0.0;
    var lng = 0.0;
    for (final v in venues) {
      lat += v.latitude;
      lng += v.longitude;
    }
    final n = venues.length;
    return LatLng(lat / n, lng / n);
  }

  LatLng get _fitTarget =>
      widget.focus ?? widget.initialCenter ?? _venuesCenter;

  static double _autoZoomFor(List<Venue> venues) {
    if (venues.length <= 1) return 14;
    final lats = venues.map((v) => v.latitude);
    final lngs = venues.map((v) => v.longitude);
    final latSpan =
        (lats.reduce((a, b) => a > b ? a : b) -
                lats.reduce((a, b) => a < b ? a : b))
            .abs();
    final lngSpan =
        (lngs.reduce((a, b) => a > b ? a : b) -
                lngs.reduce((a, b) => a < b ? a : b))
            .abs();
    if (latSpan > 2 || lngSpan > 2) return 5.8;
    if (latSpan > 1 || lngSpan > 1) return 7.2;
    if (latSpan > 0.3 || lngSpan > 0.3) return 9.5;
    return 12.5;
  }

  double get _fitZoom {
    if (widget.initialZoom != null) return widget.initialZoom!;
    final base = widget.focus != null
        ? VenueMapClustering.searchZoom
        : _autoZoomFor(_mapped);
    return (base - widget.zoomOut).clamp(4.0, 18.0);
  }

  List<Venue> _viewportVenues() {
    final bounds = _visibleBounds;
    if (bounds == null) return _mapped;
    // Pad bounds slightly so edge markers don't pop in/out.
    final latPad = (bounds.north - bounds.south).abs() * 0.15;
    final lngPad = (bounds.east - bounds.west).abs() * 0.15;
    final minLat = bounds.south - latPad;
    final maxLat = bounds.north + latPad;
    final minLng = bounds.west - lngPad;
    final maxLng = bounds.east + lngPad;
    return [
      for (final v in _mapped)
        if (v.latitude >= minLat &&
            v.latitude <= maxLat &&
            v.longitude >= minLng &&
            v.longitude <= maxLng)
          v,
    ];
  }

  MapViewport _toViewport(LatLngBounds bounds, double zoom, LatLng center) {
    return MapViewport(
      minLat: bounds.south,
      maxLat: bounds.north,
      minLng: bounds.west,
      maxLng: bounds.east,
      centerLat: center.latitude,
      centerLng: center.longitude,
      zoom: zoom,
    );
  }

  void _publishViewport() {
    final bounds = _visibleBounds;
    final callback = widget.onViewportChanged;
    if (bounds == null || callback == null) return;
    callback(_toViewport(bounds, _zoom, _mapController.camera.center));
  }

  List<VenueCluster> _clusters() {
    final inView = _viewportVenues();
    if (!widget.enableClustering) {
      return [for (final v in inView) VenueCluster.single(v)];
    }
    return VenueMapClustering.build(
      venues: inView,
      zoom: _zoom,
      anchor: widget.focus,
    );
  }

  @override
  void didUpdateWidget(covariant VenueMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final venuesChanged = !listEquals(
      oldWidget.venues.map((v) => v.id).toList(growable: false),
      widget.venues.map((v) => v.id).toList(growable: false),
    );
    if (venuesChanged) {
      _mappedCache = null;
      _mapped = _resolveMapped();
    }
    final shouldFit =
        widget.cameraFitNonce != oldWidget.cameraFitNonce ||
        (venuesChanged && _mapped.isNotEmpty);
    if (shouldFit) {
      _scheduleFit();
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _onMapEvent(MapEvent event) {
    // Only recompute clusters after interaction settles — avoids per-frame rebuilds.
    if (event is MapEventMoveEnd ||
        event is MapEventFlingAnimationEnd ||
        event is MapEventDoubleTapZoomEnd ||
        event is MapEventScrollWheelZoom) {
      final cam = event.camera;
      final nextZoom = cam.zoom;
      final nextBounds = cam.visibleBounds;
      if ((nextZoom - _zoom).abs() < 0.01 && _visibleBounds == nextBounds) {
        return;
      }
      setState(() {
        _zoom = nextZoom;
        _visibleBounds = nextBounds;
      });
      _publishViewport();
    }
  }

  void _onClusterTap(VenueCluster cluster) {
    AppHaptics.selection();
    if (cluster.isSingle) {
      widget.onVenueTap?.call(cluster.first);
      return;
    }
    if (!widget.interactive) return;
    _expandCluster(cluster);
  }

  /// Zoom until this group fills the view, so its venues split into pins.
  void _expandCluster(VenueCluster cluster) {
    final venues = cluster.venues;
    var south = venues.first.latitude;
    var north = south;
    var west = venues.first.longitude;
    var east = west;
    for (var i = 1; i < venues.length; i++) {
      final lat = venues[i].latitude;
      final lng = venues[i].longitude;
      if (lat < south) south = lat;
      if (lat > north) north = lat;
      if (lng < west) west = lng;
      if (lng > east) east = lng;
    }
    const maxZoom = 17.0;
    final tiny = (north - south) < 0.0008 && (east - west) < 0.0008;
    if (tiny || _zoom >= maxZoom - 0.05) {
      final next = (_zoom + 2).clamp(4.0, maxZoom);
      if (next <= _zoom + 0.05) return;
      _moveCamera(cluster.center, next);
      return;
    }
    final fitted = _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds(LatLng(south, west), LatLng(north, east)),
        padding: const EdgeInsets.all(88),
        maxZoom: maxZoom,
      ),
    );
    final camera = _mapController.camera;
    if (!fitted || (camera.zoom - _zoom).abs() < 0.35) {
      _moveCamera(cluster.center, (_zoom + 2).clamp(4.0, maxZoom));
      return;
    }
    setState(() {
      _zoom = camera.zoom;
      _visibleBounds = camera.visibleBounds;
    });
    _publishViewport();
  }

  Future<void> _goToMyLocation() async {
    if (_locating) return;
    AppHaptics.selection();
    final resolve = widget.resolveMyLocation;
    if (resolve == null) {
      _moveCamera(_fitTarget, _fitZoom);
      return;
    }
    setState(() => _locating = true);
    try {
      final here = await resolve();
      if (!mounted || here == null) return;
      _moveCamera(here, VenueMapClustering.myLocationZoom);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _moveCamera(LatLng target, double zoom) {
    _mapController.move(target, zoom);
    setState(() {
      _zoom = zoom;
      _visibleBounds = _mapController.camera.visibleBounds;
    });
    _publishViewport();
  }

  void _scheduleFit() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _fitMappedVenues();
      // Map size can still be settling on the first frame, so fit again.
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        _fitMappedVenues();
      });
    });
  }

  /// Keep every mapped arena on screen. A midpoint zoom can hide pins
  /// when venues sit far apart, which left Explore looking empty.
  void _fitMappedVenues() {
    if (_mapped.isEmpty) return;
    if (widget.focus != null || widget.initialCenter != null) {
      _moveCamera(_fitTarget, _fitZoom);
      return;
    }
    if (_mapped.length == 1) {
      _moveCamera(_fitTarget, _fitZoom);
      return;
    }
    var south = _mapped.first.latitude;
    var north = south;
    var west = _mapped.first.longitude;
    var east = west;
    for (var i = 1; i < _mapped.length; i++) {
      final lat = _mapped[i].latitude;
      final lng = _mapped[i].longitude;
      if (lat < south) south = lat;
      if (lat > north) north = lat;
      if (lng < west) west = lng;
      if (lng > east) east = lng;
    }
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds(LatLng(south, west), LatLng(north, east)),
        padding: const EdgeInsets.fromLTRB(72, 160, 88, 180),
        maxZoom: 13,
      ),
    );
    final camera = _mapController.camera;
    setState(() {
      _zoom = camera.zoom;
      _visibleBounds = camera.visibleBounds;
    });
    _publishViewport();
  }

  void _openDirections() {
    final venue = _mapped.isNotEmpty ? _mapped.first : null;
    if (venue == null) return;
    AppHaptics.selection();
    MapDirections.openVenue(venue);
  }

  int get _interactionFlags {
    if (!widget.interactive) return InteractiveFlag.none;
    if (widget.showControls) {
      return InteractiveFlag.all & ~InteractiveFlag.rotate;
    }
    return InteractiveFlag.pinchZoom | InteractiveFlag.drag;
  }

  @override
  Widget build(BuildContext context) {
    _mapped = _resolveMapped();
    final clusters = _clusters();
    final lockGestures = !widget.interactive;
    final openDirections = widget.openDirectionsOnTap;

    final markers = <Marker>[
      for (final cluster in clusters)
        Marker(
          key: ValueKey(
            cluster.isSingle
                ? 'v-${cluster.first.id}'
                : 'c-${cluster.center.latitude.toStringAsFixed(4)}-'
                      '${cluster.center.longitude.toStringAsFixed(4)}-'
                      '${cluster.count}',
          ),
          point: cluster.center,
          width: _MapPin.width,
          height: _MapPin.height,
          alignment: Alignment.bottomCenter,
          child: cluster.isSingle
              ? _SportPin(
                  sport: cluster.first.sport,
                  selected: cluster.first.id == widget.selectedVenueId,
                  onTap: openDirections
                      ? _openDirections
                      : () => _onClusterTap(cluster),
                )
              : _CountPin(
                  count: cluster.count,
                  onTap: () => _onClusterTap(cluster),
                ),
        ),
    ];

    Widget map = Stack(
      fit: .expand,
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: widget.initialCenter ?? _fitTarget,
            initialZoom: widget.initialZoom ?? _fitZoom,
            minZoom: 4,
            maxZoom: 18,
            onMapReady: () {
              if (_mapped.isNotEmpty && widget.initialCenter == null) {
                _scheduleFit();
                return;
              }
              _visibleBounds = _mapController.camera.visibleBounds;
              _zoom = _mapController.camera.zoom;
              _publishViewport();
            },
            onMapEvent: lockGestures ? null : _onMapEvent,
            onTap: openDirections
                ? (_, _) => _openDirections()
                : (_, _) => widget.onBackgroundTap?.call(),
            interactionOptions: InteractionOptions(flags: _interactionFlags),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: AppConfig.applicationId,
              maxNativeZoom: 19,
              keepBuffer: 2,
              panBuffer: 1,
            ),
            MarkerLayer(markers: markers),
          ],
        ),
        if (widget.showControls && widget.interactive)
          Positioned(
            top: widget.controlsTop,
            right: 12,
            child: Column(
              children: [
                _MapFab(
                  icon: Icons.my_location_rounded,
                  busy: _locating,
                  onTap: _goToMyLocation,
                ),
                8.h,
                _MapFab(
                  icon: Icons.add,
                  onTap: () {
                    AppHaptics.selection();
                    final z = (_mapController.camera.zoom + 1).clamp(4.0, 18.0);
                    _mapController.move(_mapController.camera.center, z);
                  },
                ),
                8.h,
                _MapFab(
                  icon: Icons.remove,
                  onTap: () {
                    AppHaptics.selection();
                    final z = (_mapController.camera.zoom - 1).clamp(4.0, 18.0);
                    _mapController.move(_mapController.camera.center, z);
                  },
                ),
              ],
            ),
          ),
      ],
    );

    if (widget.borderRadius != null) {
      map = ClipRRect(borderRadius: widget.borderRadius!, child: map);
    }
    return map;
  }
}

/// Locked preview map for detail screens. Tap or Directions opens maps.
class VenueMapCard extends StatelessWidget {
  const VenueMapCard({
    super.key,
    required this.title,
    required this.venues,
    this.subtitle,
    this.height = 180,
  });

  final String title;
  final String? subtitle;
  final List<Venue> venues;
  final double height;

  Venue? get _primary {
    for (final venue in venues) {
      if (venue.hasCoordinates) return venue;
    }
    return venues.isEmpty ? null : venues.first;
  }

  bool get _canDirect {
    final venue = _primary;
    if (venue == null) return false;
    if (venue.hasCoordinates) return true;
    final place = (subtitle ?? venue.location).trim();
    return place.isNotEmpty || venue.name.trim().isNotEmpty;
  }

  Future<void> _openDirections() async {
    final venue = _primary;
    if (venue == null) return;
    AppHaptics.selection();
    if (venue.hasCoordinates) {
      await MapDirections.openVenue(venue);
      return;
    }
    final place = (subtitle ?? venue.location).trim();
    final query = [
      if (venue.name.trim().isNotEmpty) venue.name.trim(),
      if (place.isNotEmpty) place,
    ].join(', ');
    await MapDirections.openQuery(query);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          title,
          style: context.textTheme.titleMedium?.copyWith(fontWeight: .w800),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          6.h,
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
              4.w,
              Text(
                subtitle!,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ).expand(),
            ],
          ),
        ],
        12.h,
        SizedBox(
          height: height,
          width: double.infinity,
          child: VenueMapView(
            venues: venues,
            showControls: false,
            interactive: false,
            openDirectionsOnTap: true,
            enableClustering: false,
            initialZoom: venues.length == 1 ? 14.5 : null,
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          ),
        ),
        if (_canDirect) ...[
          12.h,
          SizedBox(
            width: double.infinity,
            child: AppButton.outlined(
              label: AppCopy.directions,
              icon: Icons.near_me_rounded,
              onPressed: _openDirections,
            ),
          ),
        ],
      ],
    );
  }
}

/// Sport pin matching the web SportPin: sport colour, white Material glyph.
class _SportPin extends StatelessWidget {
  const _SportPin({
    required this.sport,
    required this.onTap,
    this.selected = false,
  });

  final String sport;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final game = SportGame.match(sport);
    return _MapPin(
      color: game?.foreground ?? AppColors.primary,
      selected: selected,
      onTap: onTap,
      child: Icon(game?.icon ?? Icons.sports, size: 20, color: Colors.white),
    );
  }
}

class _CountPin extends StatelessWidget {
  const _CountPin({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : '$count';
    return _MapPin(
      color: AppColors.primary,
      onTap: onTap,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 15,
          height: 1,
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({
    required this.color,
    required this.onTap,
    required this.child,
    this.selected = false,
  });

  static const width = 52.0;
  static const height = 64.0;
  static const inset = 3.0;
  static const _glyphPadding = EdgeInsets.fromLTRB(3, 3, 3, 15);

  final Color color;
  final VoidCallback onTap;
  final Widget child;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _PinPainter(color: color, selected: selected),
        child: Padding(
          padding: _glyphPadding,
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  const _PinPainter({required this.color, required this.selected});

  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _teardrop(size);
    canvas.drawShadow(path, const Color(0x590D1B14), selected ? 6 : 3, false);
    canvas.drawPath(path, Paint()..color = color);
  }

  /// One solid pin: round head, short point. Built once per size.
  static final _paths = <int, ui.Path>{};

  static ui.Path _teardrop(Size size) {
    final key = Object.hash(size.width.round(), size.height.round());
    final cached = _paths[key];
    if (cached != null) return cached;
    const inset = _MapPin.inset;
    final radius = (size.width - inset * 2) / 2;
    final cx = size.width / 2;
    final cy = inset + radius;
    final head = ui.Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: radius));
    final tail = ui.Path()
      ..moveTo(cx - radius * 0.46, cy + radius * 0.42)
      ..lineTo(cx, size.height - 1)
      ..lineTo(cx + radius * 0.46, cy + radius * 0.42)
      ..close();
    final path = ui.Path.combine(ui.PathOperation.union, head, tail);
    if (_paths.length > 4) _paths.clear();
    return _paths[key] = path;
  }

  @override
  bool shouldRepaint(covariant _PinPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.selected != selected;
}

class _MapFab extends StatelessWidget {
  const _MapFab({required this.icon, required this.onTap, this.busy = false});

  final IconData icon;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: AppColors.shadow.withValues(alpha: 0.15),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: busy
              ? const Padding(
                  padding: .all(10),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(icon, size: 18, color: AppColors.text),
        ),
      ),
    );
  }
}
