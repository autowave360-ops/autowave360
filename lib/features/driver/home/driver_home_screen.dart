import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_map.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../../learn/screens/scan_screen.dart';
import '../../places/place_picker_screen.dart';
import '../search/mechanic_results_screen.dart';
import '../tracking/request_tracking_screen.dart';
import 'nearby_map_screen.dart';
import 'widgets/active_request_banner.dart';
import 'widgets/home_panels.dart';

/// The driver's home: say where the car is, pick what you need, and find a
/// mechanic. A map shows who's nearby, and once a mechanic is coming it shows
/// them on the way and when they've arrived.
class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({
    super.key,
    required this.profile,
    required this.onOpenRecycling,
    required this.onOpenLearn,
    required this.onOpenWallet,
  });

  final Profile profile;
  final VoidCallback onOpenRecycling;
  final VoidCallback onOpenLearn;
  final VoidCallback onOpenWallet;

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  /// Lagos, used until we know where the driver is.
  static const _fallback = LatLng(6.5244, 3.3792);
  static const _heroImage = 'assets/images/intro/intro-three.jfif';

  final _map = MapController();
  bool _mapReady = false;

  Place? _place;
  LatLng? _here;
  String? _service;
  int? _budgetKobo = 1500000;
  List<MechanicSummary> _nearby = const [];

  ServiceRequest? _active;
  MechanicPoint? _mechanicAt;
  List<LatLng>? _route;
  String? _mechanicName;
  String? _watchedMechanicId;
  String? _namedRequestId;
  StreamSubscription<MechanicPoint?>? _locationSub;
  Timer? _poll;

  /// A new search is blocked while another request is still running.
  bool get _busyWithRequest => _active != null && _active!.status != RequestStatus.completed;

  bool get _mechanicOnMap => _active?.isMechanicOnMap ?? false;

  @override
  void initState() {
    super.initState();
    _loadActive();
    _locateQuietly();
    _loadNearby();
    _poll = Timer.periodic(Duration(seconds: backend.isDemo ? 5 : 15), (_) => _loadActive());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _locationSub?.cancel();
    super.dispose();
  }

  // ---- Data ------------------------------------------------------------------

  Future<void> _loadActive() async {
    try {
      final active = await backend.activeRequest();
      if (!mounted) return;
      setState(() => _active = active);
      _syncMechanic(active);
    } catch (_) {
      // Polling quietly retries; the card just stays as it was.
    }
  }

  /// Follows the mechanic's live position while they're on their way.
  void _syncMechanic(ServiceRequest? r) {
    if (r == null || !r.isMechanicOnMap) {
      _locationSub?.cancel();
      _locationSub = null;
      _watchedMechanicId = null;
      if (_mechanicAt != null || _route != null) {
        setState(() {
          _mechanicAt = null;
          _route = null;
        });
      }
      return;
    }
    if (_namedRequestId != r.id) {
      _namedRequestId = r.id;
      backend.counterpart(r.id).then((c) {
        if (mounted) setState(() => _mechanicName = c.name);
      }).catchError((_) {});
    }
    if (_watchedMechanicId != r.mechanicId) {
      _watchedMechanicId = r.mechanicId;
      _locationSub?.cancel();
      _locationSub = backend.watchMechanicLocation(r.mechanicId).listen((p) {
        if (p == null || !mounted) return;
        setState(() => _mechanicAt = p);
        _focus();
      }, onError: (_) {});
    }
    if (r.status == RequestStatus.enRoute) _loadRoute(r);
    _focus();
  }

  Future<void> _loadRoute(ServiceRequest r) async {
    try {
      final e = await backend.fetchEta(r.id, includeRoute: true);
      if (!mounted) return;
      setState(() {
        if (e.route != null && e.route!.isNotEmpty) _route = e.route;
        _mechanicAt ??= e.mechanic;
      });
      _focus();
    } catch (_) {
      // No route line; the pins still show.
    }
  }

  Future<void> _loadNearby() async {
    final centre = _place?.latLng ?? _here ?? _fallback;
    try {
      final found = await backend.searchMechanics(lat: centre.latitude, lng: centre.longitude);
      if (!mounted) return;
      setState(() => _nearby = found);
      _focus();
    } catch (_) {
      // The map works without the mechanic pins.
    }
  }

  /// Uses GPS without asking, only if the driver already allowed it.
  Future<void> _locateQuietly() async {
    if (backend.isDemo) return;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 8)),
      );
      if (!mounted) return;
      setState(() => _here = LatLng(pos.latitude, pos.longitude));
      _loadNearby();
    } catch (_) {
      // Fine: the map starts on the default area.
    }
  }

  // ---- Map camera ------------------------------------------------------------

  /// Keeps the relevant pins in view: car and mechanic while one is coming,
  /// otherwise the car (or you) and who's nearby.
  void _focus() {
    if (!_mapReady) return;
    final r = _active;
    final List<LatLng> points;
    if (r != null && r.isMechanicOnMap) {
      points = [r.pickup, ?_mechanicAt?.latLng];
    } else {
      points = [?(_place?.latLng ?? _here), for (final m in _nearby.take(15)) LatLng(m.lat, m.lng)];
    }
    if (points.isEmpty) return;
    try {
      _map.fitCamera(
        CameraFit.coordinates(coordinates: points, maxZoom: 15.5, padding: const EdgeInsets.fromLTRB(40, 70, 40, 70)),
      );
    } catch (_) {
      // The map can throw mid-layout; the next update fixes it.
    }
  }

  // ---- Actions ---------------------------------------------------------------

  void _setPlace(Place? p) {
    setState(() => _place = p);
    _loadNearby();
  }

  Future<Place?> _pickPlace() async {
    final p = await pickPlace(context, title: 'Where\'s the car?', near: _place);
    if (p != null) _setPlace(p);
    return p;
  }

  /// Search for mechanics, asking for the car's address first if we don't
  /// have it yet.
  Future<void> _findMechanic() async {
    if (_busyWithRequest) {
      showSnack(context, 'Finish or cancel your current request to search again.');
      return;
    }
    final place = _place ?? await _pickPlace();
    if (place == null || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MechanicResultsScreen(place: place, budgetKobo: _budgetKobo, service: _service)),
    );
    _loadActive();
  }

  Future<void> _openActive(ServiceRequest r) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => RequestTrackingScreen(requestId: r.id)));
    _loadActive();
  }

  void _openMap() {
    final r = _active;
    if (r != null && r.isMechanicOnMap) {
      _openActive(r);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NearbyMapScreen(center: _place?.latLng ?? _here ?? _fallback, pins: _pins)),
    );
  }

  void _scan() => Navigator.push(
        context,
        MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const ScanScreen(language: 'English')),
      );

  // ---- UI --------------------------------------------------------------------

  List<MapPin> get _pins {
    final r = _active;
    if (r != null && r.isMechanicOnMap) {
      return [MapPin(r.pickup, PinKind.you), if (_mechanicAt != null) MapPin(_mechanicAt!.latLng, PinKind.mechanic)];
    }
    final you = _place?.latLng ?? _here;
    return [
      if (you != null) MapPin(you, PinKind.you),
      for (final m in _nearby.take(15)) MapPin(LatLng(m.lat, m.lng), PinKind.mechanic),
    ];
  }

  String get _mapLabel {
    final r = _active;
    if (r != null && r.isMechanicOnMap) {
      return switch (r.status) {
        RequestStatus.arrived => 'Mechanic has arrived',
        RequestStatus.enRoute => r.etaSeconds == null ? 'On the way' : 'Arriving in ${formatEta(r.etaSeconds)}',
        _ => 'Mechanic accepted',
      };
    }
    final n = _nearby.length;
    return n == 0 ? 'Looking for mechanics' : (n == 1 ? '1 mechanic nearby' : '$n mechanics nearby');
  }

  String get _serviceLabel => _service == null ? 'All services' : serviceShortName(_service!);

  String get _budgetLabel => _budgetKobo == null ? 'Any price' : 'Up to ${formatNairaShort(_budgetKobo!)}';

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final active = _active;
    final name = p.fullName ?? p.firstName;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            await _loadActive();
            await _loadNearby();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpace.page, AppSpace.md, AppSpace.page, AppSpace.xxl),
            children: [
              Row(
                children: [
                  const LogoBadge(),
                  const Spacer(),
                  RoundIconButton(
                    icon: Icons.notifications_none_rounded,
                    tooltip: 'Notifications',
                    dot: active != null,
                    onTap: () => active != null ? _openActive(active) : showSnack(context, 'You\'re all caught up.'),
                  ),
                  const SizedBox(width: AppSpace.md),
                  InitialsAvatar(name: name, size: 48, background: AppColors.ink, foreground: Colors.white),
                ],
              ),
              const SizedBox(height: AppSpace.xl),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: Text('Hi ${p.firstName},\nwhere\'s your car?', style: AppText.h1.copyWith(fontSize: 32))),
                  RoundIconButton(icon: Icons.search_rounded, tooltip: 'Search address', onTap: _pickPlace),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.tune_rounded,
                      tooltip: 'Reset filters',
                      dark: true,
                      onTap: () => setState(() {
                        _service = null;
                        _budgetKobo = 1500000;
                      }),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    FilterPill<String?>(
                      icon: Icons.build_circle_outlined,
                      label: _serviceLabel,
                      value: _service,
                      options: [(null, 'All services'), for (final s in kServiceTypes) (s, s)],
                      onSelected: (s) => setState(() => _service = s),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    FilterPill<int?>(
                      icon: Icons.payments_outlined,
                      label: _budgetLabel,
                      value: _budgetKobo,
                      options: [for (final b in kBudgetPresets) (b, b == null ? 'Any price' : 'Up to ${formatNairaShort(b)}')],
                      onSelected: (b) => setState(() => _budgetKobo = b),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              if (active != null) ...[
                if (active.isMechanicOnMap)
                  MechanicStatusPanel(request: active, mechanicName: _mechanicName, onOpen: () => _openActive(active))
                else
                  ActiveRequestBanner(request: active, onTap: () => _openActive(active)),
                const SizedBox(height: AppSpace.lg),
              ],
              _hero(),
              if (_place != null) ...[
                const SizedBox(height: AppSpace.md),
                ItemCard(
                  icon: Icons.place_rounded,
                  title: 'Car location',
                  subtitle: _place!.address,
                  onTap: _pickPlace,
                  trailing: IconButton(
                    tooltip: 'Clear address',
                    onPressed: () => _setPlace(null),
                    icon: const Icon(Icons.close_rounded, color: AppColors.muted, size: 20),
                  ),
                ),
              ],
              SectionHeader(
                'Popular services',
                padding: const EdgeInsets.only(top: AppSpace.xl, bottom: AppSpace.md),
              ),
              SizedBox(
                height: 128,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: kServiceTypes.length - 1,
                  separatorBuilder: (_, _) => const SizedBox(width: AppSpace.md),
                  itemBuilder: (_, i) {
                    // "General repair" is what "All services" means, so it isn't a tile.
                    final s = kServiceTypes[i + 1];
                    return ServiceTile(
                      icon: serviceIcon(s),
                      label: serviceShortName(s),
                      selected: _service == s,
                      onTap: () {
                        setState(() => _service = s);
                        _findMechanic();
                      },
                    );
                  },
                ),
              ),
              const SectionHeader('Mechanics near you', padding: EdgeInsets.only(top: AppSpace.xl, bottom: AppSpace.md)),
              MapPreviewCard(
                label: _mapLabel,
                onExpand: _openMap,
                map: AppMap(
                  controller: _map,
                  center: _place?.latLng ?? _here ?? _fallback,
                  zoom: 12.5,
                  pins: _pins,
                  route: _mechanicOnMap ? _route : null,
                  interactive: false,
                  onReady: () {
                    _mapReady = true;
                    _focus();
                  },
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              ScanPromoCard(onTap: _scan),
              const SectionHeader('More on AutoWave', padding: EdgeInsets.only(top: AppSpace.xl, bottom: AppSpace.md)),
              ItemCard(
                icon: Icons.recycling_rounded,
                title: 'Recycle car parts',
                subtitle: 'Old battery, tyres or oil? Get paid for them.',
                trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                onTap: widget.onOpenRecycling,
              ),
              const SizedBox(height: AppSpace.sm),
              ItemCard(
                icon: Icons.school_rounded,
                title: 'Ask AutoLearn',
                subtitle: 'Why is my engine light on? Ask anything.',
                trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                onTap: widget.onOpenLearn,
              ),
              const SizedBox(height: AppSpace.sm),
              ItemCard(
                icon: Icons.verified_user_rounded,
                title: 'How escrow protects you',
                subtitle: 'Mechanics are paid only when you confirm the job.',
                trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                onTap: widget.onOpenWallet,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero() {
    final names = [for (final m in _nearby.take(3)) m.businessName];
    final extra = _nearby.length > 3 ? _nearby.length - 3 : 0;
    return HeroCard(
      image: _heroImage,
      height: 270,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarStack(names: names, extra: extra),
              if (_nearby.isNotEmpty) ...[
                const SizedBox(width: AppSpace.md),
                Text('nearby now', style: AppText.small.copyWith(color: Colors.white)),
              ],
            ],
          ),
          const Spacer(),
          Text(
            _place == null ? 'Add your car\'s location' : 'Ready when you are',
            style: AppText.small.copyWith(color: AppColors.onInkMuted),
          ),
          const SizedBox(height: 6),
          Text('Stuck on the road?\nGet help in minutes.', style: AppText.h1.copyWith(color: Colors.white, fontSize: 28)),
          const SizedBox(height: AppSpace.lg),
          PillCta(label: _place == null ? 'Find a mechanic' : 'Search mechanics', onTap: _findMechanic),
        ],
      ),
    );
  }
}
