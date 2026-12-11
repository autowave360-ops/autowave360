import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';

/// Top of the mechanic's home: greeting, a dark card with the online switch
/// (it decides whether new requests come in), and three numbers about the
/// workshop.
class WorkshopHeader extends StatelessWidget {
  const WorkshopHeader({super.key, required this.workshop, required this.profile, required this.onOnlineChanged});

  final WorkshopProfile? workshop;
  final Profile profile;
  final ValueChanged<bool> onOnlineChanged;

  String _rating(WorkshopProfile w) => w.ratingCount == 0 ? '–' : w.ratingAvg.toStringAsFixed(1);

  String _ratingCaption(WorkshopProfile w) {
    if (w.ratingCount == 0) return 'No reviews yet';
    if (w.ratingAvg >= 4.5) return 'Excellent';
    if (w.ratingAvg >= 4) return 'Very good';
    return 'Good';
  }

  @override
  Widget build(BuildContext context) {
    final w = workshop;
    final online = w?.isOnline ?? false;
    final name = profile.fullName ?? profile.firstName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const LogoBadge(),
            const Spacer(),
            RoundIconButton(
              icon: Icons.notifications_none_rounded,
              tooltip: 'Notifications',
              onTap: () => showSnack(context, 'You\'re all caught up.'),
            ),
            const SizedBox(width: AppSpace.md),
            InitialsAvatar(name: name, size: 48, background: AppColors.ink, foreground: Colors.white),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        Text('Hi ${profile.firstName},\nready for jobs?', style: AppText.h1.copyWith(fontSize: 32)),
        const SizedBox(height: AppSpace.lg),
        HeroCard(
          image: 'assets/images/intro/inro-one.jfif',
          height: 240,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(color: online ? Colors.white : AppColors.inkRaised, borderRadius: BorderRadius.circular(AppRadius.pill)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 9, color: online ? AppColors.ink : AppColors.onInkMuted),
                        const SizedBox(width: 7),
                        Text(
                          online ? 'Online' : 'Offline',
                          style: AppText.small.copyWith(color: online ? AppColors.ink : Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(online ? 'Drivers nearby can find you' : 'You won\'t get new requests', style: AppText.small.copyWith(color: AppColors.onInkMuted)),
              const SizedBox(height: 6),
              Text(w?.businessName ?? 'Your workshop', maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.h1.copyWith(color: Colors.white, fontSize: 28)),
              const SizedBox(height: AppSpace.lg),
              PillCta(
                label: online ? 'Go offline' : 'Go online',
                icon: online ? Icons.pause_rounded : Icons.play_arrow_rounded,
                onTap: w == null ? null : () => onOnlineChanged(!online),
              ),
            ],
          ),
        ),
        if (w != null) ...[
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(child: StatTile(label: 'Rating', value: _rating(w), caption: _ratingCaption(w), icon: Icons.star_rounded)),
              const SizedBox(width: AppSpace.md),
              Expanded(child: StatTile(label: 'Jobs done', value: '${w.jobsCompleted}', caption: w.jobsCompleted == 0 ? 'Just starting' : 'Completed', icon: Icons.handyman_rounded)),
            ],
          ),
        ],
      ],
    );
  }
}
