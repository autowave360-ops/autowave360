import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

/// The big figure at the top of the wallet, the money held in escrow, and
/// one or two actions. The main action comes first and is black: drivers
/// add money, mechanics withdraw it (or manage their bank account).
class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.availableKobo,
    required this.heldKobo,
    required this.heldLabel,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimary,
    this.secondaryLabel,
    this.secondaryIcon,
    this.onSecondary,
    this.title = 'Available balance',
  });

  final int availableKobo;
  final int heldKobo;
  final String heldLabel;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final VoidCallback? onSecondary;

  /// What the big figure is. Without a spendable balance it shows, e.g., money paid out.
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.small.copyWith(fontSize: 14)),
        const SizedBox(height: AppSpace.sm),
        FittedBox(
          alignment: Alignment.centerLeft,
          fit: BoxFit.scaleDown,
          child: Text(formatNaira(availableKobo), style: AppText.figure.copyWith(fontSize: 46)),
        ),
        const SizedBox(height: AppSpace.md),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.pill)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_rounded, size: 16, color: AppColors.ink),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$heldLabel · ${formatNaira(heldKobo)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        Row(
          children: [
            Expanded(child: _Action(label: primaryLabel, icon: primaryIcon, onTap: onPrimary, dark: true)),
            if (secondaryLabel != null && secondaryIcon != null && onSecondary != null) ...[
              const SizedBox(width: AppSpace.md),
              Expanded(child: _Action(label: secondaryLabel!, icon: secondaryIcon!, onTap: onSecondary!, dark: false)),
            ],
          ],
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.icon, required this.onTap, required this.dark});

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : AppColors.ink;
    return Material(
      color: dark ? AppColors.ink : AppColors.surface,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(fontFamily: AppText.family, fontSize: 15.5, fontWeight: FontWeight.w600, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}
