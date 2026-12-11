import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_map.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import 'mechanic_detail_screen.dart';
import 'widgets/mechanic_list_tile.dart';

/// Mechanics near the chosen address, on a map and in a list.
class MechanicResultsScreen extends StatefulWidget {
  const MechanicResultsScreen({super.key, required this.place, this.budgetKobo, this.service});

  final Place place;
  final int? budgetKobo;
  final String? service;

  @override
  State<MechanicResultsScreen> createState() => _MechanicResultsScreenState();
}

class _MechanicResultsScreenState extends State<MechanicResultsScreen> {
  static const _widestRadiusKm = 50.0;

  List<MechanicSummary>? _mechanics;
  Object? _error;
  double _radiusKm = 15;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _mechanics = null;
      _error = null;
    });
    try {
      final r = await backend.searchMechanics(
        lat: widget.place.lat,
        lng: widget.place.lng,
        budgetKobo: widget.budgetKobo,
        service: widget.service,
        radiusKm: _radiusKm,
      );
      if (mounted) setState(() => _mechanics = r);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _searchWider() {
    _radiusKm = _widestRadiusKm;
    _load();
  }

  void _open(MechanicSummary m) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MechanicDetailScreen(
          mechanic: m,
          place: widget.place,
          budgetKobo: widget.budgetKobo,
          service: widget.service,
        ),
      ),
    );
  }

  String _countLine(List<MechanicSummary> list) {
    final budget = widget.budgetKobo;
    if (budget == null) return '${list.length} available near you';
    final inBudget = list.where((m) => m.withinBudget).length;
    return '$inBudget of ${list.length} within ${formatNaira(budget)}';
  }

  @override
  Widget build(BuildContext context) {
    final list = _mechanics;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.service ?? 'Mechanics near you'),
            Text(widget.place.address, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.small),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpace.xxl),
          children: [
            SizedBox(
              height: 200,
              child: AppMap(
                center: widget.place.latLng,
                zoom: 12.6,
                interactive: false,
                pins: [
                  MapPin(widget.place.latLng, PinKind.you),
                  for (final m in list ?? const <MechanicSummary>[]) MapPin(LatLng(m.lat, m.lng), PinKind.workshop),
                ],
              ),
            ),
            if (_error != null)
              EmptyState(
                icon: Icons.wifi_off_rounded,
                title: 'Search didn\'t work',
                message: friendlyError(_error!),
                action: OutlinedButton(onPressed: _load, child: const Text('Try again')),
              )
            else if (list == null)
              const LoadingBlock()
            else if (list.isEmpty)
              EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No mechanics online nearby',
                message: 'Nobody within ${_radiusKm.round()} km is available right now. '
                    'Search a wider area or try again in a few minutes.',
                action: _radiusKm < _widestRadiusKm
                    ? ElevatedButton(onPressed: _searchWider, child: Text('Search up to ${_widestRadiusKm.round()} km'))
                    : null,
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(_countLine(list), padding: const EdgeInsets.fromLTRB(4, 20, 4, 10)),
                    GroupedList(
                      dividerIndent: 76,
                      children: [for (final m in list) MechanicListTile(mechanic: m, onTap: () => _open(m))],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
