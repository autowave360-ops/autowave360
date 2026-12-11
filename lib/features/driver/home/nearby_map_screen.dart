import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_map.dart';
import '../../../core/widgets/widgets.dart';

/// Full-screen map of the mechanics around the driver. Pan and zoom freely.
class NearbyMapScreen extends StatefulWidget {
  const NearbyMapScreen({super.key, required this.center, required this.pins});

  final LatLng center;
  final List<MapPin> pins;

  @override
  State<NearbyMapScreen> createState() => _NearbyMapScreenState();
}

class _NearbyMapScreenState extends State<NearbyMapScreen> {
  final _map = MapController();

  void _fit() {
    final points = [for (final p in widget.pins) p.point];
    if (points.isEmpty) return;
    try {
      _map.fitCamera(CameraFit.coordinates(coordinates: points, maxZoom: 15, padding: const EdgeInsets.all(72)));
    } catch (_) {
      // Mid-layout; the default view is fine.
    }
  }

  @override
  Widget build(BuildContext context) {
    final mechanics = widget.pins.where((p) => p.kind == PinKind.mechanic).length;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: AppMap(controller: _map, center: widget.center, zoom: 13, pins: widget.pins, onReady: _fit),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Row(
                children: [
                  const RoundBackButton(),
                  const SizedBox(width: AppSpace.md),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.pill)),
                    child: Text(
                      mechanics == 1 ? '1 mechanic nearby' : '$mechanics mechanics nearby',
                      style: AppText.title.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
