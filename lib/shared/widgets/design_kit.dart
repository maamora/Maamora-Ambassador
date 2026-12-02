import 'package:lucide_icons_flutter/lucide_icons_400.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/l10n/app_strings.dart';
import '../../models/models.dart';
import '../theme/app_colors.dart';
import '../../design_system/design_system.dart';
import 'animated_number.dart';

export 'app_loader.dart';

/// Shared building blocks used across every screen, so the whole app reads
/// as one consistent design system (same cards, same badges, same loading,
/// same empty states) instead of each screen inventing its own.

// ── Level names (i18n) ──────────────────────────────────────────────────────

/// Translated tier name for display. `AmbassadorLevel.label` stays the
/// model's raw English value (used by business code); screens show this.
extension AmbassadorLevelL10n on AmbassadorLevel {
  String trLabel(BuildContext context) {
    switch (this) {
      case AmbassadorLevel.neutral:
        return context.tr('dash_tier_neutral');
      case AmbassadorLevel.bronze:
        return context.tr('dash_tier_bronze');
      case AmbassadorLevel.silver:
        return context.tr('dash_tier_silver');
      case AmbassadorLevel.gold:
        return context.tr('dash_tier_gold');
    }
  }
}

// ── Level badge (bronze / silver / gold / platinum) ─────────────────────────

class LevelBadge extends StatelessWidget {
  const LevelBadge({
    super.key,
    required this.level,
    this.showRate = true,
    this.compact = false,
  });
  final AmbassadorLevel level;
  final bool showRate;
  final bool compact;

  static Color colorFor(AmbassadorLevel level) {
    switch (level) {
      case AmbassadorLevel.bronze:
        return AppColors.tierBronze;
      case AmbassadorLevel.silver:
        return AppColors.tierSilver;
      case AmbassadorLevel.gold:
        return AppColors.tierGold;
      case AmbassadorLevel.neutral:
        return AppColors.secondary;
    }
  }

  static IconData iconFor(AmbassadorLevel level) {
    switch (level) {
      case AmbassadorLevel.bronze:
      case AmbassadorLevel.silver:
      case AmbassadorLevel.gold:
        return LucideIcons400.award;
      case AmbassadorLevel.neutral:
        return LucideIcons400.trophy;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(level);
    final label = showRate
        ? '${level.trLabel(context)} · ${(level.commissionRate * 100).toInt()}%'
        : level.trLabel(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 7,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            iconFor(level),
            color: MaamoraColors.onPrimary,
            size: compact ? 12 : 14,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.tajawal(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w800,
              color: MaamoraColors.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Gradient hero card (dashboard total, wallet balance, share link) ───────

enum HeroTone { orange, navy }

class GradientHeroCard extends StatelessWidget {
  const GradientHeroCard({
    super.key,
    required this.label,
    this.value = '',
    this.amount,
    this.unit = '',
    this.caption,
    this.tone = HeroTone.orange,
    this.trailing,
    this.footer,
  });

  final String label;
  final String value;

  /// When set, the number counts up from 0 and [value] is ignored.
  final num? amount;
  final String unit;
  final String? caption;
  final HeroTone tone;
  final Widget? trailing;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = tone == HeroTone.orange
        ? MaamoraGradients.heroOrange
        : MaamoraGradients.heroNavy;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.32),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          PositionedDirectional(
            end: -30,
            top: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: MaamoraColors.onPrimary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          PositionedDirectional(
            start: -18,
            bottom: -22,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: MaamoraColors.onPrimary.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.tajawal(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: MaamoraColors.onPrimary.withValues(alpha: 0.85),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 8),
              if (amount != null)
                AnimatedNumber(
                  value: amount!,
                  suffix: unit.isEmpty ? '' : ' $unit',
                  style: GoogleFonts.tajawal(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: MaamoraColors.onPrimary,
                    height: 1.1,
                  ),
                )
              else
                Text(
                  value,
                  style: GoogleFonts.tajawal(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: MaamoraColors.onPrimary,
                    height: 1.1,
                  ),
                ),
              if (caption != null) ...[
                const SizedBox(height: 8),
                Text(
                  caption!,
                  style: GoogleFonts.tajawal(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: MaamoraColors.onPrimary.withValues(alpha: 0.85),
                  ),
                ),
              ],
              if (footer != null) ...[const SizedBox(height: 16), footer!],
            ],
          ),
        ],
      ),
    );
  }
}

// ── Stat box (used in rows of 3, like the design's "4 / 23 / 8" row) ───────

class StatBox extends StatelessWidget {
  const StatBox({
    super.key,
    required this.value,
    required this.label,
    this.icon,
  });
  final String value;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: MaamoraColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(height: 8),
          ],
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: GoogleFonts.tajawal(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.secondary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.tajawal(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section card (plain bordered card, used everywhere) ────────────────────

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: MaamoraColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: child,
    );
  }
}

// ── Section header ("Active groups", "Recent activity"...) ─────────────────

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onActionTap,
  });
  final String title;
  final String? action;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // app-design section title: orange dot + bold navy label.
        Expanded(
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: MaamoraSpacing.sm),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.tajawal(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onActionTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryText,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(
              action!,
              style: GoogleFonts.tajawal(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
          ),
      ],
    );
  }
}

// ── Empty state (no groups yet, no activity yet...) ─────────────────────────

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: MaamoraColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.cardBorder,
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: MaamoraColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppColors.primary, size: 26),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.tajawal(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.secondary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: GoogleFonts.tajawal(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

// ── List row (avatar + title/subtitle + trailing amount or chip) ───────────

class MaamoraListRow extends StatelessWidget {
  const MaamoraListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.iconColor = AppColors.primary,
    this.iconBg = MaamoraColors.primarySoft,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color iconColor;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.tajawal(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.tajawal(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

/// Thin progress bar used on group cards ("12 of 18 joined").
class ThinProgress extends StatelessWidget {
  const ThinProgress({
    super.key,
    required this.value,
    this.color = AppColors.primary,
    this.height = 8,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0.0, 1.0).toDouble();
    final reduced = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      // Animates from 0 on first build and between values afterwards.
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: reduced ? target : 0, end: target),
        duration: reduced ? Duration.zero : const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (context, animated, _) => LinearProgressIndicator(
          value: animated,
          minHeight: height,
          backgroundColor: AppColors.surfaceContainerLow,
          valueColor: AlwaysStoppedAnimation(color),
        ),
      ),
    );
  }
}
