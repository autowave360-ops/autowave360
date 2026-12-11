import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../learn/screens/autolearn_screen.dart';
import '../profile/screens/profile_screen.dart';
import '../recycling/screens/recycling_screen.dart';
import '../wallet/screens/wallet_screen.dart';
import 'home/driver_home_screen.dart';

/// Tabs for drivers.
class DriverShell extends StatefulWidget {
  const DriverShell({super.key, required this.profile});

  final Profile profile;

  @override
  State<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends State<DriverShell> {
  static const _walletTab = 1;

  int _tab = 0;
  final _walletKey = GlobalKey<WalletScreenState>();

  void _select(int i) {
    setState(() => _tab = i);
    if (i == _walletTab) _walletKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return TabShell(
      index: _tab,
      onSelected: _select,
      tabs: [
        ShellTab(
          label: 'Find help',
          icon: Icons.search_rounded,
          selectedIcon: Icons.search_rounded,
          page: DriverHomeScreen(
            profile: widget.profile,
            onOpenRecycling: () => _select(2),
            onOpenLearn: () => _select(3),
            onOpenWallet: () => _select(_walletTab),
          ),
        ),
        ShellTab(
          label: 'Wallet',
          icon: Icons.account_balance_wallet_outlined,
          selectedIcon: Icons.account_balance_wallet_rounded,
          page: WalletScreen(key: _walletKey, role: UserRole.driver),
        ),
        const ShellTab(
          label: 'Recycle',
          icon: Icons.recycling_outlined,
          selectedIcon: Icons.recycling_rounded,
          page: RecyclingScreen(),
        ),
        const ShellTab(
          label: 'Learn',
          icon: Icons.school_outlined,
          selectedIcon: Icons.school_rounded,
          page: AutoLearnScreen(role: UserRole.driver),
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
