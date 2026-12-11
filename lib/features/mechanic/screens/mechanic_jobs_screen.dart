import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../services/location_publisher.dart';
import '../widgets/active_job_card.dart';
import '../widgets/incoming_request_card.dart';
import '../widgets/job_history_row.dart';
import '../widgets/workshop_header.dart';

/// The mechanic's home: the online switch, new requests to answer, the job
/// in progress, and recent history.
class MechanicJobsScreen extends StatefulWidget {
  const MechanicJobsScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<MechanicJobsScreen> createState() => _MechanicJobsScreenState();
}

class _MechanicJobsScreenState extends State<MechanicJobsScreen> {
  WorkshopProfile? _workshop;
  List<ServiceRequest>? _jobs;
  StreamSubscription<List<ServiceRequest>>? _sub;
  Timer? _tick;
  final _announced = <String>{};

  @override
  void initState() {
    super.initState();
    _loadWorkshop();
    _listen();
    // Redraws countdowns while a request is waiting for an answer.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && (_jobs ?? const []).any((j) => j.status == RequestStatus.requested)) setState(() {});
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _tick?.cancel();
    LocationPublisher.instance.stop();
    super.dispose();
  }

  Future<void> _loadWorkshop() async {
    try {
      final w = await backend.myWorkshop();
      if (mounted) setState(() => _workshop = w);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _listen() {
    _sub?.cancel();
    _sub = backend.watchMechanicJobs().listen(
      (rows) {
        if (!mounted) return;
        final fresh = rows.where((r) => r.status == RequestStatus.requested && !_announced.contains(r.id)).toList();
        setState(() => _jobs = rows);
        for (final r in fresh) {
          _announced.add(r.id);
          showSnack(context, 'New request: ${r.serviceType}');
        }
        LocationPublisher.instance.sync(rows);
      },
      onError: (Object e) {
        if (mounted) showError(context, e);
      },
    );
  }

  Future<void> _setOnline(bool online) async {
    final before = _workshop;
    setState(() => _workshop = _workshop?.copyWith(isOnline: online));
    try {
      await backend.setOnline(online);
      if (!mounted) return;
      showSnack(context, online ? 'You\'re online. Drivers nearby can find you.' : 'You\'re offline. You won\'t get new requests.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _workshop = before);
      showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobs = _jobs ?? const <ServiceRequest>[];
    final now = DateTime.now();
    final incoming = jobs.where((j) => j.status == RequestStatus.requested && j.respondBy.isAfter(now)).toList();
    final active = jobs
        .where((j) =>
            (j.isActive && j.status != RequestStatus.requested) ||
            (j.status == RequestStatus.completed && j.paymentStatus == PaymentStatus.held))
        .toList();
    final history = jobs
        .where((j) => j.status != RequestStatus.requested && !active.contains(j))
        .take(10)
        .toList();
    final online = _workshop?.isOnline ?? true;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => _listen(),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.page, AppSpace.md, AppSpace.page, 0),
                child: WorkshopHeader(workshop: _workshop, profile: widget.profile, onOnlineChanged: _setOnline),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.page, AppSpace.xs, AppSpace.page, AppSpace.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_jobs == null)
                    const LoadingBlock()
                  else ...[
                    if (incoming.isNotEmpty) ...[
                      SectionHeader(incoming.length == 1 ? 'New request' : '${incoming.length} new requests'),
                      for (final j in incoming)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.md),
                          child: IncomingRequestCard(job: j, workshop: _workshop),
                        ),
                    ],
                    if (active.isNotEmpty) ...[
                      const SectionHeader('Current job'),
                      for (final j in active)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.md),
                          child: ActiveJobCard(job: j),
                        ),
                    ],
                    if (incoming.isEmpty && active.isEmpty)
                      EmptyState(
                        icon: online ? Icons.notifications_active_outlined : Icons.do_not_disturb_on_outlined,
                        title: online ? 'Waiting for requests' : 'You\'re offline',
                        message: online
                            ? 'Keep the app open. New requests from drivers within ${_workshop?.serviceRadiusKm ?? 15} km show up here.'
                            : 'Go online to receive requests from drivers near your workshop.',
                      ),
                    if (history.isNotEmpty) ...[
                      const SectionHeader('Recent'),
                      for (final j in history) ...[
                        JobHistoryRow(job: j),
                        const SizedBox(height: AppSpace.sm + 2),
                      ],
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
