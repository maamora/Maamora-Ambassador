import 'package:lucide_icons_flutter/lucide_icons_400.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../shared/widgets/shared_app_bar.dart';
import '../../../features/admin/screens/admin_profile_screen.dart';
import '../providers/admin_groups_provider.dart';
import '../providers/pending_ambassadors_provider.dart';
import 'admin_dashboard_screen.dart';
import 'admin_invite_ambassador_screen.dart';
import 'admin_ambassadors_pending_screen.dart';
import 'admin_ambassadors_list_screen.dart';
import 'admin_groups_pending_screen.dart';
import 'admin_commissions_screen.dart';
import 'admin_audit_log_screen.dart';
import '../../../design_system/design_system.dart';
import '../../../core/l10n/app_strings.dart';

// ── Design tokens ──────────────────────────────────────────────────────────
const Color _primary = MaamoraColors.primary;
const Color _surface = MaamoraColors.surface;
const Color _onSurfaceVariant = MaamoraColors.textSecondary;

/// Admin navigation shell with 4 bottom-nav tabs that match the screenshots:
///   [Apps]  [Ambassadors]  [Groups]  [Settings]
///
/// "Apps" = Invite ambassador (main admin action)
/// "Ambassadors" = sub-tabs for Pending + All ambassadors
/// "Groups" = Completed groups pending commission
/// "Settings" = Commissions + Audit log
class AdminNavigationScreen extends ConsumerStatefulWidget {
  const AdminNavigationScreen({super.key});

  @override
  ConsumerState<AdminNavigationScreen> createState() =>
      _AdminNavigationScreenState();
}

class _AdminNavigationScreenState extends ConsumerState<AdminNavigationScreen> {
  int _currentIndex = 0;
  // Ambassadors sub-tab: 0 = Pending, 1 = All
  int _ambassadorsSubTab = 0;
  // Settings sub-tab: 0 = Commissions, 1 = Audit Log
  int _settingsSubTab = 0;

  // Navigate from dashboard quick-action to a specific tab
  void _navigateFromDashboard(String section) {
    switch (section) {
      case 'invites':
        setState(() => _currentIndex = 0);
        break;
      case 'pending_ambassadors':
        setState(() {
          _currentIndex = 1;
          _ambassadorsSubTab = 0;
        });
        break;
      case 'groups':
        setState(() => _currentIndex = 2);
        break;
      case 'commissions':
        setState(() {
          _currentIndex = 3;
          _settingsSubTab = 0;
        });
        break;
      case 'audit':
        setState(() {
          _currentIndex = 3;
          _settingsSubTab = 1;
        });
        break;
    }
  }

  String _getTitle() {
    switch (_currentIndex) {
      case 0:
        return context.tr('ad_apps_title');
      case 1:
        return _ambassadorsSubTab == 0
            ? context.tr('ad_tab_candidatures')
            : context.tr('ad_nav_amb');
      case 2:
        return context.tr('ad_full_groups');
      case 3:
        return _settingsSubTab == 0
            ? context.tr('ad_comm_title')
            : context.tr('ad_log_title');
      default:
        return 'Admin';
    }
  }

  Widget _buildCurrentPage() {
    switch (_currentIndex) {
      case 0:
        // Invite ambassador — the primary "Apps" tab
        return const AdminInviteAmbassadorScreen();
      case 1:
        // Ambassadors tab with sub-tabs
        return _AmbassadorsTabWrapper(
          currentSubTab: _ambassadorsSubTab,
          onSubTabChanged: (i) => setState(() => _ambassadorsSubTab = i),
        );
      case 2:
        return const AdminGroupsPendingScreen();
      case 3:
        // Settings tab: commissions + audit log
        return _SettingsTabWrapper(
          currentSubTab: _settingsSubTab,
          onSubTabChanged: (i) => setState(() => _settingsSubTab = i),
        );
      default:
        return AdminDashboardScreen(onNavigateTo: _navigateFromDashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SharedAppBar(
        title: _getTitle(),
        onAvatarTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => DraggableScrollableSheet(
            initialChildSize: 0.75,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (ctx, scrollController) => Container(
              decoration: const BoxDecoration(
                color: MaamoraColors.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(MaamoraRadius.sheet),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: MaamoraColors.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      child: const AdminProfileContent(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: MaamoraFadeThroughSwitcher(
        pageKey: _currentIndex,
        child: _buildCurrentPage(),
      ),
      bottomNavigationBar: _AdminBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        pendingAmbassadors:
            ref.watch(pendingAmbassadorsCountProvider).value ?? 0,
        pendingGroups: ref.watch(adminGroupsProvider).pendingCommissionCount,
      ),
    );
  }
}

// ── Ambassadors tab with sub-tabs ─────────────────────────────────────────

class _AmbassadorsTabWrapper extends ConsumerWidget {
  final int currentSubTab;
  final void Function(int) onSubTabChanged;

  const _AmbassadorsTabWrapper({
    required this.currentSubTab,
    required this.onSubTabChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingAmbassadorsCount =
        ref.watch(pendingAmbassadorsCountProvider).value ?? 0;

    return Column(
      children: [
        // Sub-tab bar
        Container(
          color: MaamoraColors.surface,
          padding: const EdgeInsets.symmetric(
            horizontal: MaamoraSpacing.lg,
            vertical: MaamoraSpacing.sm,
          ),
          child: Wrap(
            spacing: MaamoraSpacing.sm,
            runSpacing: MaamoraSpacing.sm,
            children: [
              _SubTabChip(
                label: context.tr('ad_pending'),
                isActive: currentSubTab == 0,
                badge: pendingAmbassadorsCount,
                onTap: () => onSubTabChanged(0),
              ),
              _SubTabChip(
                label: context.tr('ad_filter_all'),
                isActive: currentSubTab == 1,
                onTap: () => onSubTabChanged(1),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: MaamoraColors.surfaceLow),
        Expanded(
          child: MaamoraFadeThroughSwitcher(
            pageKey: currentSubTab,
            child: currentSubTab == 0
                ? const AdminAmbassadorsPendingScreen()
                : const AdminAmbassadorsListScreen(),
          ),
        ),
      ],
    );
  }
}

// ── Settings tab with sub-tabs ────────────────────────────────────────────

class _SettingsTabWrapper extends StatelessWidget {
  final int currentSubTab;
  final void Function(int) onSubTabChanged;

  const _SettingsTabWrapper({
    required this.currentSubTab,
    required this.onSubTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: MaamoraColors.surface,
          padding: const EdgeInsets.symmetric(
            horizontal: MaamoraSpacing.lg,
            vertical: MaamoraSpacing.sm,
          ),
          child: Wrap(
            spacing: MaamoraSpacing.sm,
            runSpacing: MaamoraSpacing.sm,
            children: [
              _SubTabChip(
                label: context.tr('ad_tab_commissions'),
                isActive: currentSubTab == 0,
                onTap: () => onSubTabChanged(0),
              ),
              _SubTabChip(
                label: context.tr('ad_log_title'),
                isActive: currentSubTab == 1,
                onTap: () => onSubTabChanged(1),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: MaamoraColors.surfaceLow),
        Expanded(
          child: MaamoraFadeThroughSwitcher(
            pageKey: currentSubTab,
            child: currentSubTab == 0
                ? const AdminCommissionsScreen()
                : const AdminAuditLogScreen(),
          ),
        ),
      ],
    );
  }
}

// ── Sub-tab chip ──────────────────────────────────────────────────────────

class _SubTabChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final int? badge;
  final VoidCallback onTap;

  const _SubTabChip({
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final count = badge ?? 0;
    return Semantics(
      button: true,
      selected: isActive,
      label: count > 0 ? '$label, $count' : label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: MaamoraMotion.reduced(context)
              ? Duration.zero
              : MaamoraDurations.fast,
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(
            horizontal: MaamoraSpacing.lg,
            vertical: MaamoraSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: isActive ? _primary : MaamoraColors.surfaceLow,
            borderRadius: BorderRadius.circular(MaamoraRadius.chip),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: GoogleFonts.tajawal(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isActive ? MaamoraColors.onPrimary : _onSurfaceVariant,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: MaamoraSpacing.xs + 2),
                _CountBadge(
                  count: count,
                  background: isActive
                      ? MaamoraColors.onPrimary.withValues(alpha: 0.3)
                      : _primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Admin Bottom Nav Bar ──────────────────────────────────────────────────

class _AdminBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final void Function(int) onTap;
  final int pendingAmbassadors;
  final int pendingGroups;

  const _AdminBottomNavBar({
    required this.currentIndex,
    required this.onTap,
    required this.pendingAmbassadors,
    required this.pendingGroups,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        boxShadow: [
          BoxShadow(
            color: MaamoraColors.shadowInk.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _AdminNavItem(
                icon: LucideIcons400.layoutGrid,
                label: context.tr('ad_nav_apps'),
                isActive: currentIndex == 0,
                onTap: () => onTap(0),
              ),
              _AdminNavItem(
                icon: LucideIcons400.users,
                label: context.tr('ad_nav_amb'),
                isActive: currentIndex == 1,
                badge: pendingAmbassadors,
                onTap: () => onTap(1),
              ),
              _AdminNavItem(
                icon: LucideIcons400.package,
                label: context.tr('ad_nav_groups'),
                isActive: currentIndex == 2,
                badge: pendingGroups,
                onTap: () => onTap(2),
              ),
              _AdminNavItem(
                icon: LucideIcons400.wallet,
                label: context.tr('ad_nav_fin'),
                isActive: currentIndex == 3,
                onTap: () => onTap(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final int? badge;
  final VoidCallback onTap;

  const _AdminNavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final count = badge ?? 0;
    // Equal share of the bar width (a fixed 72dp cut « Ambassadeurs »).
    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: count > 0 ? '$label, $count' : label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      icon,
                      color: isActive ? _primary : _onSurfaceVariant,
                      size: 24,
                    ),
                    if (count > 0)
                      PositionedDirectional(
                        top: -6,
                        end: -10,
                        child: _CountBadge(count: count, background: _primary),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.tajawal(
                    // Small active label → AA orange companion.
                    color: isActive
                        ? MaamoraColors.primaryText
                        : _onSurfaceVariant,
                    fontSize: 10.5,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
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

/// Count pill: a circle for 1 digit, grows for 2+ digits (never clipped).
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count, required this.background});

  final int count;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: MaamoraSpacing.xs),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(MaamoraRadius.chip),
        border: Border.all(color: MaamoraColors.surface, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: GoogleFonts.tajawal(
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.w800,
          color: MaamoraColors.onPrimary,
        ),
      ),
    );
  }
}
