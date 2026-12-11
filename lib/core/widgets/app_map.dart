import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/env.dart';
import '../theme/app_colors.dart';

enum PinKind { you, mechanic, workshop, centre }

class MapPin {
  const MapPin(this.point, this.kind);

  final LatLng point;
  final PinKind kind;
}

/// OpenStreetMap-based map (no Google billing needed). See [Env.mapTileUrl].
class AppMap extends StatelessWidget {
  const AppMap({
    super.key,
    this.controller,
    required this.center,
    this.zoom = 14,
    this.pins = const [],
    this.route,
    this.interactive = true,
    this.onReady,
  });

  final MapController? controller;
  final LatLng center;
  final double zoom;
  final List<MapPin> pins;
  final List<LatLng>? route;
  final bool interactive;
  final VoidCallback? onReady;

  @override
  Widget build(BuildContext context) {
    final line = route;
    // The tiles come in colour from OpenStreetMap; the app is black and white.
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        0.2126, 0.7152, 0.0722, 0, 0, //
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0, 0, 0, 1, 0,
      ]),
      child: _buildMap(line),
    );
  }

  Widget _buildMap(List<LatLng>? line) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        backgroundColor: const Color(0xFFE8E8E8),
        onMapReady: onReady,
        interactionOptions: InteractionOptions(
          flags: interactive ? (InteractiveFlag.all & ~InteractiveFlag.rotate) : InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(urlTemplate: Env.mapTileUrl, userAgentPackageName: 'io.autowave.app', maxZoom: 19),
        if (line != null && line.length > 1)
          PolylineLayer(
            polylines: [
              Polyline(points: line, strokeWidth: 7, color: Colors.white),
              Polyline(points: line, strokeWidth: 4.5, color: AppColors.ink),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final p in pins)
              Marker(
                point: p.point,
                width: p.kind == PinKind.mechanic ? 52 : 40,
                height: p.kind == PinKind.mechanic ? 52 : 40,
                child: _PinView(kind: p.kind),
              ),
          ],
        ),
        const SimpleAttributionWidget(
          source: Text('OpenStreetMap', style: TextStyle(fontSize: 11)),
          backgroundColor: Color(0xCCFFFFFF),
        ),
      ],
    );
  }
}

class _PinView extends StatelessWidget {
  const _PinView({required this.kind});

  final PinKind kind;

  @override
  Widget build(BuildContext context) {
    const shadow = [BoxShadow(color: Color(0x33000000), blurRadius: 8)];
    switch (kind) {
      case PinKind.you:
        return Center(
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: AppColors.location,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: shadow,
            ),
          ),
        );
      case PinKind.mechanic:
        return Container(
          decoration: BoxDecoration(
            color: AppColors.signal,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.ink, width: 3),
            boxShadow: shadow,
          ),
          child: const Icon(Icons.build_rounded, color: AppColors.ink, size: 24),
        );
      case PinKind.workshop:
        return _round(AppColors.ink, Icons.build_rounded);
      case PinKind.centre:
        return _round(AppColors.go, Icons.recycling_rounded);
    }
  }

  Widget _round(Color color, IconData icon) => Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8)],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      );
}
