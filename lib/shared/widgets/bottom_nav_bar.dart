import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons_400.dart';

import '../../core/l10n/app_strings.dart';
import '../../design_system/design_system.dart';

/// Ambassador bottom bar — the maamora.ma app-design navigation:
/// • white bar, outline icons (Lucide 400) with 11px labels; the selected
///   destination is orange, the others muted grey;
/// • the core action — Partage — is a raised orange disc in the middle with
///   an orange glow (the design's « معاً » button);
/// • a 5th slot opens the profile page (it stays a pushed route, exactly as
///   the avatar in the top bar does).
class SharedBottomNavBar extends StatefulWidget {
  const SharedBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onProfileTap,
  });

  /// 0 Accueil · 1 Leaders · 2 Partage · 3 Portefeuille.
  final int currentIndex;
  final Function(int) onTap;

  /// Opens the profile page; the slot is hidden when null.
  final VoidCallback? onProfileTap;

  @override
  State<SharedBottomNavBar> createState() => _SharedBottomNavBarState();
}

class _SharedBottomNavBarState extends State<SharedBottomNavBar> {
  void _select(int index) {
    if (index == widget.currentIndex) return;
    HapticFeedback.selectionClick();
    widget.onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: MaamoraColors.surface,
        border: const Border(top: BorderSide(color: MaamoraColors.border)),
        boxShadow: [
          BoxShadow(
            color: MaamoraColors.shadowInk.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: SizedBox(
          height: 64,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _item(0, LucideIcons400.house, context.tr('nav_home')),
              _item(1, LucideIcons400.trophy, context.tr('nav_board')),
              _CenterAction(
                label: context.tr('nav_share'),
                active: widget.currentIndex == 2,
                onTap: () => _select(2),
              ),
              _item(3, LucideIcons400.wallet, context.tr('nav_wallet')),
              if (widget.onProfileTap != null)
                _NavItem(
                  icon: LucideIcons400.user,
                  label: context.tr('nav_profile'),
                  active: false,
                  onTap: widget.onProfileTap!,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int index, IconData icon, String label) => _NavItem(
    icon: icon,
    label: label,
    active: widget.currentIndex == index,
    onTap: () => _select(index),
  );
}

TextStyle _labelStyle(bool active) => GoogleFonts.tajawal(
  fontSize: 11,
  height: 1.2,
  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
  color: active ? MaamoraColors.primaryText : MaamoraColors.textSecondary,
);

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = MaamoraMotion.reduced(context)
        ? Duration.zero
        : MaamoraDurations.fast;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TweenAnimationBuilder<Color?>(
                tween: ColorTween(
                  end: active ? MaamoraColors.primary : MaamoraColors.textFaint,
                ),
                duration: duration,
                builder: (context, c, _) => Icon(icon, size: 22, color: c),
              ),
              const SizedBox(height: MaamoraSpacing.xs),
              AnimatedDefaultTextStyle(
                duration: duration,
                style: _labelStyle(active),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Raised orange disc for the main action, overlapping the bar's top edge.
class _CenterAction extends StatelessWidget {
  const _CenterAction({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduced = MaamoraMotion.reduced(context);
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Transform.translate(
                offset: const Offset(0, -14),
                child: AnimatedScale(
                  scale: active ? 1.0 : 0.94,
                  duration: reduced ? Duration.zero : MaamoraDurations.fast,
                  child: Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                        colors: [
                          MaamoraGradients.heroOrangeTo,
                          MaamoraColors.primary,
                        ],
                      ),
                      border: Border.all(
                        color: MaamoraColors.surface,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: MaamoraColors.primary.withValues(alpha: 0.55),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                          spreadRadius: -6,
                        ),
                      ],
                    ),
                    child: const Icon(
                      LucideIcons400.share2,
                      size: 22,
                      color: MaamoraColors.onPrimary,
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -10),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _labelStyle(true).copyWith(
                    color: active
                        ? MaamoraColors.primaryText
                        : MaamoraColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
