import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// The building blocks of AutoWave's look: soft grey page, big rounded white
/// cards, round icon buttons, pill buttons, and one dark hero card per screen.

/// Round white button for the corner of a screen (back, search, bell).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.size = 48,
    this.dark = false,
    this.dot = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final double size;

  /// Black button with a white icon.
  final bool dark;

  /// Small marker for "something new" (unread notifications).
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: dark ? AppColors.ink : AppColors.surface,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: size * 0.46, color: dark ? Colors.white : AppColors.ink),
                if (dot)
                  Positioned(
                    right: size * 0.27,
                    top: size * 0.25,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        shape: BoxShape.circle,
                        border: Border.all(color: dark ? AppColors.ink : AppColors.surface, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round white back arrow that pops the screen.
class RoundBackButton extends StatelessWidget {
  const RoundBackButton({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: RoundIconButton(
        icon: Icons.arrow_back_rounded,
        tooltip: 'Back',
        size: size,
        onTap: () => Navigator.maybePop(context),
      ),
    );
  }
}

/// A pill-shaped call to action with a round arrow at the end. White on dark
/// cards, black on light ones.
class PillCta extends StatelessWidget {
  const PillCta({super.key, required this.label, required this.onTap, this.dark = false, this.icon = Icons.arrow_forward_rounded});

  final String label;
  final VoidCallback? onTap;
  final bool dark;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? AppColors.ink : Colors.white;
    final fg = dark ? Colors.white : AppColors.ink;
    return Material(
      color: bg,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 6, 6, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: TextStyle(fontFamily: AppText.family, fontSize: 15.5, fontWeight: FontWeight.w600, color: fg)),
              const SizedBox(width: 16),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: dark ? Colors.white : AppColors.ink, shape: BoxShape.circle),
                child: Icon(icon, size: 20, color: dark ? AppColors.ink : Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The dark card at the top of a screen: a photo (if it loads) fading into
/// black, with [child] laid over it.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.image, this.height = 250, this.padding = const EdgeInsets.all(AppSpace.xl)});

  final Widget child;

  /// Asset path. A missing file leaves a plain dark card.
  final String? image;
  final double height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sheet - 4),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.ink),
            if (image != null)
              Image.asset(image!, fit: BoxFit.cover, alignment: Alignment.topCenter, errorBuilder: (_, _, _) => const SizedBox.shrink()),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x66000000), Color(0xE6000000)],
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// A small row of overlapping round avatars, with a "+3" at the end.
class AvatarStack extends StatelessWidget {
  const AvatarStack({super.key, required this.names, this.extra = 0, this.size = 38});

  final List<String> names;
  final int extra;
  final double size;

  String _initials(String n) {
    final parts = n.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final overlap = size * 0.66;
    final count = names.length + (extra > 0 ? 1 : 0);
    return SizedBox(
      width: count == 0 ? 0 : size + overlap * (count - 1),
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < names.length; i++)
            Positioned(
              left: overlap * i,
              child: _Dot(
                size: size,
                background: i.isEven ? Colors.white : const Color(0xFFD9DCE0),
                child: Text(_initials(names[i]), style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w800, color: AppColors.ink)),
              ),
            ),
          if (extra > 0)
            Positioned(
              left: overlap * names.length,
              child: _Dot(
                size: size,
                background: AppColors.inkRaised,
                child: Text('+$extra', style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.background, required this.child});

  final double size;
  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle, border: Border.all(color: AppColors.ink, width: 2)),
      child: child,
    );
  }
}

/// A number with a label, in a soft white card: "Rating 4.8 Good".
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.caption, this.icon});

  final String label;
  final String value;
  final String? caption;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.surface - 4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 16, color: AppColors.muted), const SizedBox(width: 6)],
              Expanded(child: Text(label, style: AppText.small, overflow: TextOverflow.ellipsis)),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(value, style: AppText.h1.copyWith(fontSize: 28)),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(caption!, style: AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 12.5)),
          ],
        ],
      ),
    );
  }
}

/// Round icon over a label, in a tall white card: "Brakes".
class ServiceTile extends StatelessWidget {
  const ServiceTile({super.key, required this.icon, required this.label, required this.onTap, this.selected = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.ink : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.surface - 2),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 92,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(color: selected ? AppColors.inkRaised : AppColors.canvas, shape: BoxShape.circle),
                  child: Icon(icon, size: 24, color: selected ? Colors.white : AppColors.ink),
                ),
                const SizedBox(height: 10),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.small.copyWith(color: selected ? Colors.white : AppColors.ink, fontWeight: FontWeight.w600, fontSize: 12.5, height: 1.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A single item in a list, as its own rounded white card: a round icon, a
/// title and detail, and something at the end (a price, a check, an arrow).
class ItemCard extends StatelessWidget {
  const ItemCard({super.key, required this.title, this.subtitle, this.icon, this.leading, this.trailing, this.onTap});

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final lead = leading ??
        (icon == null
            ? null
            : Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(color: AppColors.canvas, shape: BoxShape.circle),
                child: Icon(icon, size: 22, color: AppColors.ink),
              ));
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.surface - 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: 14),
          child: Row(
            children: [
              if (lead != null) ...[lead, const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.title),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.small),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: AppSpace.md), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// A small white pill that opens a menu: "All services ⌄".
class FilterPill<T> extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      initialValue: value,
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      itemBuilder: (_) => [for (final (v, l) in options) PopupMenuItem<T>(value: v, child: Text(l))],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.pill)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.ink),
            const SizedBox(width: 8),
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600, fontSize: 14))),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: AppColors.ink),
          ],
        ),
      ),
    );
  }
}

/// Small round logo for the top-left of home screens.
class LogoBadge extends StatelessWidget {
  const LogoBadge({super.key, this.size = 46});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
      child: Icon(Icons.waves_rounded, color: Colors.white, size: size * 0.5),
    );
  }
}
