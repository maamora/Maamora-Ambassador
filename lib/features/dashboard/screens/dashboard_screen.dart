import 'package:lucide_icons_flutter/lucide_icons_400.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/ambassador_state_provider.dart';
import '../../../models/models.dart';
import '../../../shared/design/app_motion.dart';
import '../../../shared/design/app_tokens.dart';
import '../../../shared/navigation/app_routes.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/design_kit.dart';
import '../../../shared/widgets/animated_number.dart';
import '../../../design_system/design_system.dart';
import '../../../shared/widgets/responsive.dart';
import '../../groups/providers/my_groups_provider.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/dashboard_skeleton.dart';
import '../widgets/group_card.dart';
import '../widgets/level_progress_card.dart';

/// Home tab of the Ambassador app: earnings, level progress and active groups.
///
/// Business logic is unchanged (same providers, same calls). What changed:
/// layout hierarchy (money first), reusable components, staggered entrance
/// animations, skeleton loading, pull-to-refresh and a two-column layout on
/// wide screens.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(walletBalanceProvider);
    await Future.wait<void>([
      ref.read(myGroupsProvider.notifier).refresh(),
      ref
          .read(walletBalanceProvider.future)
          .then<void>((_) {}, onError: (_) {}),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ambassadorStateProvider);
    final ambassador = state.ambassador;

    final Widget body;
    if (state.isLoading) {
      body = const DashboardSkeleton(key: ValueKey('loading'));
    } else if (ambassador == null) {
      body = _DashboardError(
        key: const ValueKey('error'),
        message: state.errorMessage,
        onRetry: () => ref.invalidate(ambassadorStateProvider),
      );
    } else {
      body = _DashboardContent(
        key: const ValueKey('content'),
        ambassador: ambassador,
        onRefresh: () => _refresh(ref),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        // Respect the user's font size, but keep the layout from breaking.
        child: MediaQuery.withClampedTextScaling(
          minScaleFactor: 1.0,
          maxScaleFactor: 1.3,
          child: AnimatedSwitcher(
            duration: AppMotion.medium,
            switchInCurve: Curves.easeOut,
            child: body,
          ),
        ),
      ),
    );
  }
}

// ── Content ─────────────────────────────────────────────────────────────────

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent({
    super.key,
    required this.ambassador,
    required this.onRefresh,
  });

  final Ambassador ambassador;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(myGroupsProvider);

    // Each block gets an entrance index: the stagger is what makes the page
    // feel alive instead of popping in all at once.
    // app-design « معاً » hero: greeting, total earned and the three key
    // numbers on one navy panel.
    final hero = _CommunityHero(
      ambassador: ambassador,
      groupsCount: groupsAsync.value?.length ?? 0,
    ).enter(context, index: 0);
    final level = LevelProgressCard(
      ambassador: ambassador,
    ).enter(context, index: 3);
    final cta = AppButton(
      label: context.tr('dash_new_group'),
      leadingIcon: LucideIcons400.plus,
      onPressed: () => context.push(AppRoutes.createGroup),
    ).enter(context, index: 4);
    final groups = _GroupsSection(
      groupsAsync: groupsAsync,
      commissionRate: ambassador.level.commissionRate,
    ).enter(context, index: 5);

    const gap = SizedBox(height: AppSpacing.lg);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ResponsiveBody(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Tablets / landscape: two columns. Phones: one column.
                if (constraints.maxWidth >= 720) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [hero, gap, level],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            cta,
                            const SizedBox(height: AppSpacing.xl),
                            groups,
                          ],
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    hero,
                    gap,
                    level,
                    gap,
                    cta,
                    const SizedBox(height: AppSpacing.xl),
                    groups,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

// ── Earnings hero (wallet balance) ──────────────────────────────────────────

// ── Stats ───────────────────────────────────────────────────────────────────

// ── Groups ──────────────────────────────────────────────────────────────────

class _GroupsSection extends ConsumerWidget {
  const _GroupsSection({
    required this.groupsAsync,
    required this.commissionRate,
  });

  final AsyncValue<List<DealGroup>> groupsAsync;
  final double commissionRate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: context.tr('dash_my_groups'),
          action: context.tr('dash_see_all'),
          onActionTap: () => context.push(AppRoutes.myGroups),
        ),
        const SizedBox(height: AppSpacing.sm),
        groupsAsync.when(
          data: (groups) {
            final active = groups
                .where((g) => g.status != DealGroupStatus.cancelled)
                .take(2)
                .toList();
            if (active.isEmpty) {
              return EmptyState(
                icon: LucideIcons400.users,
                title: context.tr('dash_no_groups'),
                subtitle: context.tr('dash_no_groups_sub'),
              );
            }
            return Column(
              children: [
                for (var i = 0; i < active.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: GroupCard(
                      key: ValueKey(active[i].id),
                      group: active[i],
                      commissionRate: commissionRate,
                    ).enter(context, index: i),
                  ),
              ],
            );
          },
          loading: () => const AppSkeletonList(count: 2),
          error: (_, _) => _InlineError(
            message: context.tr('dash_load_groups_error'),
            onRetry: () => ref.read(myGroupsProvider.notifier).refresh(),
          ),
        ),
      ],
    );
  }
}

// ── Errors ──────────────────────────────────────────────────────────────────

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Row(
        children: [
          const ExcludeSemantics(
            child: Icon(
              LucideIcons400.circleAlert,
              size: AppIconSize.lg,
              color: AppColors.error,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(message, style: context.text.bodyMedium)),
          TextButton(
            onPressed: onRetry,
            child: Text(context.tr('common_retry')),
          ),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // Same error presentation as every other screen (icon, text, retry).
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MaamoraSpacing.screen),
        child: MaamoraErrorState(
          title: message ?? context.tr('dash_error_title'),
          onRetry: onRetry,
        ),
      ),
    );
  }
}

// ── Hero (app-design « معاً » panel) ────────────────────────────────────────

class _CommunityHero extends ConsumerWidget {
  const _CommunityHero({required this.ambassador, required this.groupsCount});

  final Ambassador ambassador;
  final int groupsCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(walletBalanceProvider);
    final name = ambassador.fullName.trim().split(' ').first;
    final unit = context.tr('dash_unit_dh');

    return Container(
      padding: const EdgeInsets.all(MaamoraSpacing.screen),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MaamoraRadius.sheet),
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [MaamoraColors.textPrimary, MaamoraGradients.heroNavyFrom],
        ),
        boxShadow: [
          BoxShadow(
            color: MaamoraColors.shadowInk.withValues(alpha: 0.2),
            blurRadius: 24,
            offset: const Offset(0, 10),
            spreadRadius: -14,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('dash_greeting', args: {'name': name}),
                      style: context.text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: MaamoraColors.onPrimary,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: MaamoraSpacing.xs),
                    Text(
                      context.tr('dash_subtitle'),
                      style: context.text.bodySmall?.copyWith(
                        color: MaamoraColors.onNavyMuted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MaamoraSpacing.md),
              LevelBadge(level: ambassador.level, showRate: false),
            ],
          ),
          const SizedBox(height: MaamoraSpacing.screen),
          // Inner translucent card, like the design's savings card.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(MaamoraSpacing.lg),
            decoration: BoxDecoration(
              color: MaamoraColors.onNavyTile,
              borderRadius: BorderRadius.circular(MaamoraRadius.card),
              border: Border.all(
                color: MaamoraColors.onPrimary.withValues(alpha: 0.08),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('dash_total_earned'),
                  style: context.text.bodySmall?.copyWith(
                    color: MaamoraColors.onNavy,
                  ),
                ),
                const SizedBox(height: MaamoraSpacing.xs),
                balance.when(
                  data: (value) => AnimatedNumber(
                    value: value,
                    suffix: ' $unit',
                    style: context.text.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: MaamoraColors.primary,
                      height: 1.1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  loading: () => const SizedBox(
                    height: 36,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: MaamoraColors.primary,
                        ),
                      ),
                    ),
                  ),
                  error: (_, _) => Text(
                    context.tr('dash_balance_error'),
                    style: context.text.bodyMedium?.copyWith(
                      color: MaamoraColors.onNavy,
                    ),
                  ),
                ),
                const SizedBox(height: MaamoraSpacing.xs),
                Text(
                  context.tr('dash_paid_friday'),
                  style: context.text.labelSmall?.copyWith(
                    color: MaamoraColors.onNavyMuted,
                  ),
                ),
                const SizedBox(height: MaamoraSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: _HeroTile(
                        value: '$groupsCount',
                        label: context.tr('dash_groups'),
                      ),
                    ),
                    const SizedBox(width: MaamoraSpacing.sm),
                    Expanded(
                      child: _HeroTile(
                        value: '${ambassador.totalValidatedMembers}',
                        label: context.tr('dash_referrals'),
                      ),
                    ),
                    const SizedBox(width: MaamoraSpacing.sm),
                    Expanded(
                      child: _HeroTile(
                        value: ambassador.level.trLabel(context),
                        label: context.tr('dash_level'),
                        accent: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroTile extends StatelessWidget {
  const _HeroTile({
    required this.value,
    required this.label,
    this.accent = false,
  });

  final String value;
  final String label;

  /// Orange value, like the design's level tile.
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: MaamoraSpacing.md,
          horizontal: MaamoraSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: MaamoraColors.onNavyTile,
          borderRadius: BorderRadius.circular(MaamoraRadius.input),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: accent ? MaamoraColors.primary : MaamoraColors.onPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall?.copyWith(
                color: MaamoraColors.onNavyMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
