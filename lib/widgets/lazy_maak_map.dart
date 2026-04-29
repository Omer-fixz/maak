import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:latlong2/latlong.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';

// ─── Lazy Map Loading Strategy ───────────────────────────────────────────────
// يحمّل الخريطة فقط عند الحاجة لتوفير البطارية والبيانات
// استخدم في: preview قبل الحجز | أثناء الرحلة | بعد الرحلة

final _tileCache = MemCacheStore();

class LazyMaakMap extends StatefulWidget {
  final LatLng? initialCenter;
  final double initialZoom;
  final List<Marker>? markers;
  final List<Polyline>? polylines;
  final bool showLocateButton;
  final bool showRefreshButton;
  final VoidCallback? onMapReady;

  const LazyMaakMap({
    super.key,
    this.initialCenter,
    this.initialZoom = 14.0,
    this.markers,
    this.polylines,
    this.showLocateButton = true,
    this.showRefreshButton = false,
    this.onMapReady,
  });

  @override
  State<LazyMaakMap> createState() => _LazyMaakMapState();
}

class _LazyMaakMapState extends State<LazyMaakMap>
    with SingleTickerProviderStateMixin {
  late final MapController _mapController;
  bool _mapInitialized = false;

  static const LatLng _defaultCenter = LatLng(15.5007, 32.5599);

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    // defer map init to next frame — يخفف الـ jank
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _mapInitialized = true);
      widget.onMapReady?.call();
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _locateMe() {
    final center = widget.initialCenter ?? _defaultCenter;
    _mapController.move(center, 15);
  }

  @override
  Widget build(BuildContext context) {
    final center = widget.initialCenter ?? _defaultCenter;

    return Stack(
      children: [
        if (!_mapInitialized)
          // Skeleton loading — يحاكي حجم الخريطة بدون ما يحمّل tiles
          Container(
            color: Colors.grey.shade200,
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryColor),
                  SizedBox(height: 12),
                  Text('جاري تحميل الخريطة...',
                      style: TextStyle(color: AppTheme.textLight)),
                ],
              ),
            ),
          )
        else
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: widget.initialZoom,
              interactionOptions:
                  const InteractionOptions(flags: InteractiveFlag.all),
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'maak.fixz',
                maxNativeZoom: 19,
                keepBuffer: 3,
                tileProvider: CachedTileProvider(
                  store: _tileCache,
                  maxStale: const Duration(days: 7),
                ),
              ),
              if (widget.polylines != null && widget.polylines!.isNotEmpty)
                PolylineLayer(polylines: widget.polylines!),
              if (widget.markers != null && widget.markers!.isNotEmpty)
                MarkerLayer(markers: widget.markers!),
            ],
          ),

        // أزرار التحكم
        if (widget.showLocateButton || widget.showRefreshButton)
          Positioned(
            bottom: 24,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.showLocateButton)
                  FloatingActionButton.small(
                    heroTag: 'lazy_locate',
                    backgroundColor: AppTheme.white,
                    foregroundColor: AppTheme.primaryColor,
                    elevation: 4,
                    onPressed: _locateMe,
                    child: const Icon(Icons.my_location_rounded),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ─── Helper: Build a simple route polyline ───────────────────────────────────

List<Polyline> buildRoutePolyline(LatLng from, LatLng to,
    {Color? color, double strokeWidth = 4.0}) {
  return [
    Polyline(
      points: [from, to],
      color: color ?? AppTheme.accentColor.withValues(alpha: 0.85),
      strokeWidth: strokeWidth,
      pattern: const StrokePattern.dotted(),
    ),
  ];
}

// ─── Helper: Simple marker builder ───────────────────────────────────────────

Marker buildSimpleMarker(LatLng point,
    {IconData icon = Icons.location_on,
    Color color = AppTheme.primaryColor,
    String? label}) {
  return Marker(
    point: point,
    width: 80,
    height: label != null ? 72 : 48,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: color.withValues(alpha: 0.4),
                  blurRadius: 8,
                  spreadRadius: 2)
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        if (label != null) ...[
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ],
    ),
  );
}

