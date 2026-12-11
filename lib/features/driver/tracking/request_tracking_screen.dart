import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/geo.dart';
import '../../../core/widgets/app_map.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../../wallet/widgets/top_up_sheet.dart';
import 'widgets/pay_escrow_sheet.dart';
import 'widgets/request_outcome_view.dart';
import 'widgets/review_sheet.dart';
import 'widgets/tracking_panel.dart';
import 'widgets/waiting_for_mechanic_view.dart';

/// Everything the driver sees after sending a request:
/// waiting → accepted (pay into escrow) → live map with ETA → arrived →
/// working → done (release payment, rate the mechanic).
class RequestTrackingScreen extends StatefulWidget {
  const RequestTrackingScreen({super.key, required this.requestId});

  final String requestId;

  @override
  State<RequestTrackingScreen> createState() => _RequestTrackingScreenState();
}

class _RequestTrackingScreenState extends State<RequestTrackingScreen> {
  final _map = MapController();
  ServiceRequest? _request;
  MechanicPoint? _mechanicAt;
  List<LatLng>? _route;
  int? _etaSeconds;
  int? _etaMeters;
  Counterpart? _mechanic;

  StreamSubscription<ServiceRequest?>? _requestSub;
  StreamSubscription<MechanicPoint?>? _locationSub;
  Timer? _etaTimer;
  Timer? _tick;
  String? _watchedMechanicId;
  bool _mapReady = false;
  bool _notFound = false;
  bool _expiryRequested = false;
  bool _reviewPrompted = false;
  bool _reviewed = false;

  String get _mechanicName => _mechanic?.name ?? 'your mechanic';

  @override
  void initState() {
    super.initState();
    _requestSub = backend.watchRequest(widget.requestId).listen(
      _onRequest,
      onError: (_) {
        if (mounted && _request == null) setState(() => _notFound = true);
      },
    );
    // Drives the response countdown, and asks the server to expire the
    // request as soon as the mechanic's time is up.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final r = _request;
      if (!mounted || r == null || r.status != RequestStatus.requested) return;
      if (!_expiryRequested && r.respondBy.isBefore(DateTime.now())) {
        _expiryRequested = true;
        backend.expireStale().catchError((_) {});
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _requestSub?.cancel();
    _locationSub?.cancel();
    _etaTimer?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  // ---- Live data -----------------------------------------------------------

  void _onRequest(ServiceRequest? r) {
    if (!mounted) return;
    if (r == null) {
      setState(() => _notFound = true);
      return;
    }
    final previous = _request;
    setState(() {
      _request = r;
      if (r.etaSeconds != null) _etaSeconds = r.etaSeconds;
      if (r.distanceMeters != null) _etaMeters = r.distanceMeters;
    });
    if (previous?.status != r.status) _onStatusChanged(r);
    if (previous?.paymentStatus != r.paymentStatus && r.paymentStatus == PaymentStatus.released) {
      _maybePromptReview();
    }
  }

  void _onStatusChanged(ServiceRequest r) {
    if (r.status != RequestStatus.requested) _loadMechanic();

    if (r.isMechanicOnMap) {
      _watchMechanic(r.mechanicId);
    } else {
      _locationSub?.cancel();
      _locationSub = null;
      _watchedMechanicId = null;
    }

    if (r.status == RequestStatus.enRoute) {
      _startEtaPolling();
    } else {
      _etaTimer?.cancel();
      _etaTimer = null;
      if (r.status != RequestStatus.accepted) _route = null;
    }

    if (r.status == RequestStatus.completed && r.paymentStatus == PaymentStatus.released) _maybePromptReview();
  }

  void _watchMechanic(String mechanicId) {
    if (_watchedMechanicId == mechanicId) return;
    _watchedMechanicId = mechanicId;
    _locationSub?.cancel();
    _locationSub = backend.watchMechanicLocation(mechanicId).listen(
      (p) {
        if (p == null || !mounted) return;
        setState(() => _mechanicAt = p);
        _fitCamera();
      },
      onError: (_) {},
    );
  }

  Future<void> _loadMechanic() async {
    try {
      final c = await backend.counterpart(widget.requestId);
      if (mounted) setState(() => _mechanic = c);
    } catch (_) {
      // The panel falls back to "Your mechanic".
    }
  }

  void _startEtaPolling() {
    if (_etaTimer != null) return;
    _refreshEta(includeRoute: true);
    _etaTimer = Timer.periodic(
      Duration(seconds: backend.isDemo ? 5 : 30),
      (_) => _refreshEta(includeRoute: _route == null || backend.isDemo),
    );
  }

  Future<void> _refreshEta({required bool includeRoute}) async {
    try {
      final e = await backend.fetchEta(widget.requestId, includeRoute: includeRoute);
      if (!mounted) return;
      setState(() {
        _etaSeconds = e.seconds ?? _etaSeconds;
        _etaMeters = e.meters ?? _etaMeters;
        if (e.route != null && e.route!.isNotEmpty) _route = e.route;
        _mechanicAt ??= e.mechanic;
      });
      _fitCamera();
    } catch (_) {
      // Routing service unavailable: estimate from straight-line distance.
      final r = _request, m = _mechanicAt;
      if (r == null || m == null || !mounted) return;
      final km = haversineKm(m.lat, m.lng, r.pickupLat, r.pickupLng);
      setState(() {
        _etaSeconds = roughEtaSeconds(km);
        _etaMeters = (km * 1000).round();
      });
    }
  }

  /// Keeps both the car and the mechanic in view.
  void _fitCamera() {
    final r = _request;
    if (!_mapReady || r == null) return;
    final m = _mechanicAt;
    try {
      if (m == null) {
        _map.move(r.pickup, 15);
        return;
      }
      final sw = LatLng(math.min(m.lat, r.pickupLat), math.min(m.lng, r.pickupLng));
      final ne = LatLng(math.max(m.lat, r.pickupLat), math.max(m.lng, r.pickupLng));
      if (sw == ne) {
        _map.move(r.pickup, 16);
      } else {
        _map.fitCamera(
          CameraFit.bounds(bounds: LatLngBounds(sw, ne), padding: const EdgeInsets.fromLTRB(60, 90, 60, 60), maxZoom: 16),
        );
      }
    } catch (_) {
      // The map can throw if it's mid-layout; the next update fixes it.
    }
  }

  // ---- Actions ---------------------------------------------------------------

  Future<void> _cancel() async {
    final ok = await confirmAction(
      context,
      title: 'Cancel this request?',
      message: _request?.paymentStatus == PaymentStatus.held
          ? 'The mechanic will be told, and your payment goes straight back to your wallet.'
          : 'The mechanic will be told.',
      confirmLabel: 'Cancel request',
      cancelLabel: 'Keep it',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await backend.cancelRequest(widget.requestId);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _pay() async {
    final r = _request!;
    final price = r.quotedPriceKobo!;
    final ok = await showPayEscrowSheet(context, amountKobo: price, mechanicName: _mechanicName);
    if (!ok || !mounted) return;
    try {
      await backend.fundEscrow(r.id);
      if (mounted) showSnack(context, '${formatNaira(price)} is now held safely in escrow');
    } catch (e) {
      if (!mounted) return;
      if (!friendlyError(e).contains('Not enough')) {
        showError(context, e);
        return;
      }
      // Not enough in the wallet: offer a top-up for the difference, then try again.
      final summary = await backend.walletSummary();
      if (!mounted) return;
      final added = await showTopUpSheet(
        context,
        summary,
        suggestedKobo: math.max(price - summary.availableKobo, 10000),
      );
      if (added && mounted) _pay();
    }
  }

  Future<void> _release() async {
    final price = formatNaira(_request!.quotedPriceKobo!);
    final ok = await confirmAction(
      context,
      title: 'Release $price?',
      message: 'Only do this if $_mechanicName has finished the job and you\'re happy with it. This can\'t be undone.',
      confirmLabel: 'Release payment',
      cancelLabel: 'Not yet',
    );
    if (!ok || !mounted) return;
    await backend.releaseEscrow(_request!.id);
    if (mounted) showSnack(context, 'Payment released. Thank you!');
  }

  Future<void> _dispute() async {
    final reason = await promptText(
      context,
      title: 'Report a problem',
      message: 'Your payment stays on hold while AutoWave reviews what happened.',
      hint: 'What went wrong?',
      maxLines: 3,
      confirmLabel: 'Report',
      destructive: true,
    );
    if (reason == null || !mounted) return;
    try {
      await backend.disputeEscrow(widget.requestId, reason);
      if (mounted) showSnack(context, 'Reported. We\'ll contact you within 24 hours.');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _maybePromptReview() async {
    if (_reviewPrompted) return;
    _reviewPrompted = true;
    try {
      if (await backend.hasReviewed(widget.requestId)) {
        if (mounted) setState(() => _reviewed = true);
        return;
      }
    } catch (_) {
      // If we can't tell, ask; the server rejects duplicates anyway.
    }
    if (mounted) _openReview();
  }

  Future<void> _openReview() async {
    final r = _request;
    if (r == null) return;
    final draft = await showReviewSheet(context, mechanicName: _mechanicName);
    if (draft == null || !mounted) return;
    try {
      await backend.submitReview(requestId: r.id, mechanicId: r.mechanicId, rating: draft.rating, comment: draft.comment);
      if (!mounted) return;
      setState(() => _reviewed = true);
      showSnack(context, 'Thanks for your review!');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _call() {
    final phone = _mechanic?.phone;
    if (phone != null) launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')));
  }

  // ---- Build -------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_notFound) {
      return const RequestOutcomeView(
        icon: Icons.search_off_rounded,
        title: 'Request not found',
        message: 'This request is no longer available.',
        actionLabel: 'Back to home',
      );
    }
    final r = _request;
    if (r == null) return Scaffold(appBar: AppBar(), body: const LoadingBlock());

    return switch (r.status) {
      RequestStatus.requested => WaitingForMechanicView(request: r, onCancel: _cancel),
      RequestStatus.rejected => const RequestOutcomeView(
          icon: Icons.sentiment_dissatisfied_rounded,
          title: 'Mechanic unavailable',
          message: 'This mechanic can\'t take your request right now. Try another one nearby.',
          actionLabel: 'Find another mechanic',
        ),
      RequestStatus.expired => const RequestOutcomeView(
          icon: Icons.timer_off_rounded,
          title: 'No response',
          message: 'The mechanic didn\'t respond in time. Try another one nearby.',
          actionLabel: 'Find another mechanic',
        ),
      RequestStatus.cancelled => RequestOutcomeView(
          icon: Icons.cancel_outlined,
          title: 'Request cancelled',
          message: r.paymentStatus == PaymentStatus.refunded
              ? 'Your payment has been returned to your wallet.'
              : (r.cancelReason ?? 'This request was cancelled.'),
          actionLabel: 'Back to home',
        ),
      _ => _liveView(r),
    };
  }

  Widget _liveView(ServiceRequest r) {
    final mechanicAt = _mechanicAt;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: AppMap(
              controller: _map,
              center: r.pickup,
              zoom: 15,
              route: r.status == RequestStatus.enRoute ? _route : null,
              pins: [
                MapPin(r.pickup, PinKind.you),
                if (mechanicAt != null && r.isMechanicOnMap) MapPin(mechanicAt.latLng, PinKind.mechanic),
              ],
              onReady: () {
                _mapReady = true;
                _fitCamera();
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.md),
              child: Material(
                color: AppColors.surface,
                shape: const CircleBorder(),
                elevation: 2,
                child: IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: TrackingPanel(
              request: r,
              mechanic: _mechanic,
              etaSeconds: _etaSeconds,
              etaMeters: _etaMeters,
              mechanicOnMap: mechanicAt != null,
              reviewed: _reviewed,
              onCall: _call,
              onPay: _pay,
              onRelease: _release,
              onDispute: _dispute,
              onReview: _openReview,
              onCancel: _cancel,
            ),
          ),
        ],
      ),
    );
  }
}
