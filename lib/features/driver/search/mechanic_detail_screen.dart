import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../tracking/request_tracking_screen.dart';
import 'widgets/mechanic_stats.dart';
import 'widgets/request_mechanic_sheet.dart';
import 'widgets/review_tile.dart';

/// A mechanic's profile with reviews, and the button to request them.
class MechanicDetailScreen extends StatefulWidget {
  const MechanicDetailScreen({super.key, required this.mechanic, required this.place, this.budgetKobo, this.service});

  final MechanicSummary mechanic;
  final Place place;
  final int? budgetKobo;
  final String? service;

  @override
  State<MechanicDetailScreen> createState() => _MechanicDetailScreenState();
}

class _MechanicDetailScreenState extends State<MechanicDetailScreen> {
  List<Review>? _reviews;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    try {
      final r = await backend.mechanicReviews(widget.mechanic.id);
      if (mounted) setState(() => _reviews = r);
    } catch (_) {
      if (mounted) setState(() => _reviews = const []);
    }
  }

  Future<void> _request() async {
    final m = widget.mechanic;
    final draft = await showRequestMechanicSheet(
      context,
      mechanic: m,
      initialService: widget.service ?? (m.services.isNotEmpty ? m.services.first : 'General repair'),
      budgetKobo: widget.budgetKobo,
    );
    if (draft == null || !mounted) return;
    try {
      final id = await backend.createRequest(
        mechanicId: m.id,
        serviceType: draft.service,
        description: draft.note,
        place: widget.place,
        budgetKobo: widget.budgetKobo,
      );
      if (!mounted) return;
      // Back to home underneath, so "back" from tracking lands somewhere sensible.
      final nav = Navigator.of(context);
      nav.popUntil((r) => r.isFirst);
      nav.push(MaterialPageRoute(builder: (_) => RequestTrackingScreen(requestId: id)));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.mechanic;
    final reviews = _reviews;
    final bio = m.bio ?? '';
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.page, 0, AppSpace.page, AppSpace.xl),
        children: [
          Row(
            children: [
              InitialsAvatar(name: m.businessName, size: 64),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.businessName, style: AppText.h2),
                    const SizedBox(height: 6),
                    Text(m.baseAddress, style: AppText.small),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          MechanicStats(mechanic: m),
          if (bio.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(bio, style: AppText.body),
          ],
          const SectionHeader('Services'),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              for (final s in m.services)
                Chip(avatar: const Icon(Icons.check_rounded, size: 16, color: AppColors.go), label: Text(s)),
            ],
          ),
          SectionHeader(
            'Reviews',
            trailing: m.ratingCount > 0 ? Stars(rating: m.ratingAvg, size: 18) : null,
          ),
          if (reviews == null)
            const LoadingBlock(height: 100)
          else if (reviews.isEmpty)
            Text('No reviews yet. Be the first after your job.', style: AppText.body.copyWith(color: AppColors.muted))
          else
            GroupedList(children: [for (final r in reviews) ReviewTile(review: r)]),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Starts from', style: AppText.small),
                Text(formatNaira(m.minPriceKobo), style: AppText.price.copyWith(fontSize: 18)),
              ],
            ),
            const SizedBox(width: AppSpace.lg),
            Expanded(
              child: ElevatedButton(
                style: ButtonKind.accent.style,
                onPressed: _request,
                child: const Text('Request this mechanic'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
