import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/config/env.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/backend.dart';
import '../../data/models/models.dart';

/// Opens full-screen address search. Resolves to the chosen [Place], or null.
Future<Place?> pickPlace(
  BuildContext context, {
  String title = 'Where are you?',
  String hint = 'Street, area or landmark',
  Place? near,
}) {
  return Navigator.of(context).push<Place>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => PlacePickerScreen(title: title, hint: hint, near: near),
    ),
  );
}

class PlacePickerScreen extends StatefulWidget {
  const PlacePickerScreen({super.key, required this.title, required this.hint, this.near});

  final String title;
  final String hint;

  /// Bias suggestions towards this place.
  final Place? near;

  @override
  State<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends State<PlacePickerScreen> {
  final _input = TextEditingController();

  /// One session per search, so Google bills autocomplete + details as one.
  final _session = '${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1 << 30)}';

  Timer? _debounce;
  List<PlaceSuggestion> _results = const [];
  bool _loading = false;
  bool _locating = false;
  String? _error;

  /// Ignores late replies from older keystrokes.
  int _query = 0;

  @override
  void initState() {
    super.initState();
    if (backend.isDemo) _search('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () => _search(text));
  }

  Future<void> _search(String text) async {
    final q = ++_query;
    if (text.trim().length < 2 && !backend.isDemo) {
      setState(() {
        _results = const [];
        _error = null;
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final r = await backend.placeAutocomplete(
        text,
        lat: widget.near?.lat,
        lng: widget.near?.lng,
        country: Env.defaultCountry,
        session: _session,
      );
      if (!mounted || q != _query) return;
      setState(() {
        _results = r;
        _error = null;
      });
    } catch (e) {
      if (!mounted || q != _query) return;
      setState(() => _error = friendlyError(e));
    } finally {
      if (mounted && q == _query) setState(() => _loading = false);
    }
  }

  Future<void> _choose(PlaceSuggestion s) async {
    setState(() => _loading = true);
    try {
      final place = await backend.placeDetails(s, session: _session);
      if (mounted) Navigator.pop(context, place);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showError(context, e);
    }
  }

  Future<void> _useMyLocation() async {
    if (backend.isDemo) {
      Navigator.pop(
        context,
        const Place(address: 'Sabo, Yaba, Lagos (current location)', title: 'Current location', lat: 6.5071, lng: 3.3794),
      );
      return;
    }
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const AppException('Turn on location (GPS) and try again.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw const AppException('Allow location access to use where you are now.');
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );
      if (!mounted) return;
      final label = 'Current location (${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)})';
      Navigator.pop(context, Place(address: label, title: 'Current location', lat: pos.latitude, lng: pos.longitude));
    } catch (e) {
      if (mounted) {
        showError(context, e is TimeoutException ? const AppException('Couldn\'t get a GPS fix. Type your address instead.') : e);
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(widget.title),
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.xs, AppSpace.lg, AppSpace.sm),
            child: TextField(
              controller: _input,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: widget.hint,
                fillColor: AppColors.canvas,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _loading
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : null,
              ),
            ),
          ),
          ListRow(
            leading: _locating
                ? const SizedBox(
                    width: 40,
                    height: 40,
                    child: Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : const IconBadge(Icons.my_location_rounded, color: AppColors.location),
            title: 'Use my current location',
            subtitle: 'Best when you\'re with the car',
            trailing: const SizedBox.shrink(),
            onTap: _locating ? null : _useMyLocation,
          ),
          const Divider(indent: AppSpace.lg, endIndent: AppSpace.lg),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Text(_error!, style: AppText.body.copyWith(color: AppColors.alert)),
            ),
          Expanded(
            child: ListView.separated(
              itemCount: _results.length,
              separatorBuilder: (_, _) => const Divider(indent: 70),
              itemBuilder: (_, i) {
                final s = _results[i];
                return ListRow(
                  leading: const SizedBox(width: 40, child: Icon(Icons.place_outlined, color: AppColors.muted)),
                  title: s.title,
                  subtitle: s.subtitle,
                  trailing: const SizedBox.shrink(),
                  onTap: () => _choose(s),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
