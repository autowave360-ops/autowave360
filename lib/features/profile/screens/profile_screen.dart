import 'package:flutter/material.dart';

import '../../../app/session.dart';
import '../../../core/config/env.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../../onboarding/screens/workshop_setup_screen.dart';
import 'edit_profile_screen.dart';

/// Who you are, settings, help, and (for drivers) past jobs.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<ServiceRequest> _jobs = const [];

  bool get _isMechanic => widget.profile.role == UserRole.mechanic;

  @override
  void initState() {
    super.initState();
    if (!_isMechanic) _loadJobs();
  }

  Future<void> _loadJobs() async {
    try {
      final jobs = await backend.myJobs(limit: 15);
      if (mounted) setState(() => _jobs = jobs);
    } catch (_) {
      // The list is optional; leave it empty.
    }
  }

  Future<void> _editProfile() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditProfileScreen(profile: widget.profile)),
    );
    if (saved == true) refreshSession();
  }

  Future<void> _editWorkshop() async {
    try {
      final w = await backend.myWorkshop();
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => WorkshopSetupScreen(existing: w)));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _showHelp() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Help and safety'),
        content: const Text(
          'In danger on the road? Move to a safe spot, switch on your hazard lights and call 112.\n\n'
          'For a problem with a job or payment, use "Report a problem" on the job. '
          'Your payment stays in escrow while we look into it.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
  }

  Future<void> _signOut() async {
    final ok = await confirmAction(context, title: 'Sign out?', confirmLabel: 'Sign out', cancelLabel: 'Cancel');
    if (ok) await backend.signOut();
  }

  static String _statusLabel(RequestStatus s) => switch (s) {
        RequestStatus.completed => 'Done',
        RequestStatus.cancelled => 'Cancelled',
        RequestStatus.rejected => 'Declined',
        RequestStatus.expired => 'No response',
        _ => 'In progress',
      };

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final name = (p.fullName ?? '').trim().isEmpty ? 'Your profile' : p.fullName!;
    final contact = [if (p.phone != null) p.phone!, if (p.email != null) p.email!].join('\n');

    return TabPage(
      title: 'Profile',
      children: [
        const SizedBox(height: AppSpace.md),
        Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.sheet - 4)),
          child: Column(
            children: [
              InitialsAvatar(name: name, size: 78, background: AppColors.ink, foreground: Colors.white),
              const SizedBox(height: AppSpace.md),
              Text(name, textAlign: TextAlign.center, style: AppText.h2),
              if (contact.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(contact, textAlign: TextAlign.center, style: AppText.small),
              ],
              const SizedBox(height: AppSpace.md),
              StatusPill(_isMechanic ? 'Mechanic' : 'Driver', tone: Tone.brand),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        ItemCard(
          icon: Icons.person_outline_rounded,
          title: 'Name and phone',
          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          onTap: _editProfile,
        ),
        const SizedBox(height: AppSpace.sm + 2),
        if (_isMechanic) ...[
          ItemCard(
            icon: Icons.storefront_outlined,
            title: 'Workshop details',
            trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            onTap: _editWorkshop,
          ),
          const SizedBox(height: AppSpace.sm + 2),
        ],
        ItemCard(
          icon: Icons.health_and_safety_outlined,
          title: 'Help and safety',
          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          onTap: _showHelp,
        ),
        const SizedBox(height: AppSpace.sm + 2),
        ItemCard(
          leading: Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(color: AppColors.alertSoft, shape: BoxShape.circle),
            child: const Icon(Icons.logout_rounded, size: 22, color: AppColors.alert),
          ),
          title: 'Sign out',
          onTap: _signOut,
        ),
        if (_jobs.isNotEmpty) ...[
          const SectionHeader('Your jobs'),
          for (final j in _jobs) ...[
            ItemCard(
              icon: Icons.build_rounded,
              title: j.serviceType,
              subtitle: formatDateTime(j.createdAt),
              trailing: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (j.quotedPriceKobo != null)
                    Text(formatNaira(j.quotedPriceKobo!), style: AppText.title.copyWith(fontWeight: FontWeight.w800)),
                  Text(_statusLabel(j.status), style: AppText.small),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.sm + 2),
          ],
        ],
        const SizedBox(height: AppSpace.xl),
        Center(child: Text(Env.demo ? 'AutoWave demo' : 'AutoWave', style: AppText.small)),
      ],
    );
  }
}
