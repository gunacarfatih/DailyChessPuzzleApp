import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class ProfileSection extends StatelessWidget {
  const ProfileSection({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.initiallyExpanded = false,
    this.onExpansionChanged,
  });
  final Widget title;
  final IconData icon;
  final List<Widget> children;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onExpansionChanged;

  static BoxDecoration get decoration => BoxDecoration(
    color: AppTheme.profileSurfaceColor,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(
      color: AppTheme.profileGoldColor.withValues(alpha: 0.35),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    decoration: decoration,
    child: ExpansionTile(
      initiallyExpanded: initiallyExpanded,
      onExpansionChanged: onExpansionChanged,
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
      minTileHeight: 52,
      iconColor: AppTheme.profileGoldColor,
      collapsedIconColor: AppTheme.profileGoldColor,
      leading: Icon(icon, color: AppTheme.profileGoldColor, size: 22),
      title: DefaultTextStyle.merge(
        style: const TextStyle(fontWeight: FontWeight.w700),
        child: title,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: children,
    ),
  );
}
