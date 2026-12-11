import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../learn/screens/autolearn_screen.dart';
import '../profile/screens/profile_screen.dart';
import '../wallet/screens/wallet_screen.dart';
import 'screens/mechanic_jobs_screen.dart';

/// Tabs for mechanics.
class MechanicShell extends StatefulWidget {
  const MechanicShell({super.key, required this.profile});

  final Profile profile;

  @override
  State<MechanicShell> createState() => _MechanicShellState();
}

class _MechanicShellState extends State<MechanicShell> {
  static const _earningsTab = 1;

  int _tab = 0;
  final _walletKey = GlobalKey<WalletScreenState>();

  void _select(int i) {
    setState(() => _tab = i);
    if (i == _earningsTab) _walletKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return TabShell(
      index: _tab,
      onSelected: _select,
      tabs: [
        ShellTab(
          label: 'Jobs',
          icon: Icons.handyman_outlined,
          selectedIcon: Icons.handyman_rounded,
          page: MechanicJobsScreen(profile: widget.profile),
        ),
        ShellTab(
          label: 'Earnings',
          icon: Icons.account_balance_wallet_outlined,
          selectedIcon: Icons.account_balance_wallet_rounded,
          page: WalletScreen(key: _walletKey, role: UserRole.mechanic),
        ),
        const ShellTab(
          label: 'Learn',
          icon: Icons.school_outlined,
          selectedIcon: Icons.school_rounded,
          page: AutoLearnScreen(role: UserRole.mechanic),
        ),
        ShellTab(
          label: 'Profile',
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          page: ProfileScreen(profile: widget.profile),
        ),
      ],
    );
  }
}
