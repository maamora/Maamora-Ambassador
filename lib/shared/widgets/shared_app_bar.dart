import 'package:lucide_icons_flutter/lucide_icons_400.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/services/ambassador_state_provider.dart';
import '../navigation/app_routes.dart';
import '../theme/app_colors.dart';
import '../../design_system/design_system.dart';

/// Maamora navbar, shared by every signed-in page.
///
/// Same look as the main Maamora site header, without search and cart:
///   [Maamora]  ········  [language ▾]  [(W) name]
///
/// Pushed pages (create group, rules, admin details...) pass [pageTitle] to
/// get a slim second row with a back arrow and the page title, so the navbar
/// itself stays identical everywhere.
class SharedAppBar extends ConsumerWidget implements PreferredSizeWidget {
  /// Kept only so existing callers keep compiling. Tab titles now live in the
  /// bottom navigation; use [pageTitle] for pushed pages.
  final String title;
  final String? pageTitle;
  final VoidCallback? onBack;
  final String? avatarUrl;
  final bool hasNotification;
  final VoidCallback? onNotificationTap;

  /// Custom action for the profile chip. If null and [profileEnabled] is true,
  /// the ambassador profile page is opened.
  final VoidCallback? onAvatarTap;
  final bool profileEnabled;

  static const double _barHeight = 64;
  static const double _titleRowHeight = 46;

  const SharedAppBar({
    super.key,
    this.title = '',
    this.pageTitle,
    this.onBack,
    this.avatarUrl,
    this.hasNotification = false,
    this.onNotificationTap,
    this.onAvatarTap,
    this.profileEnabled = true,
  });

  @override
  Size get preferredSize => Size.fromHeight(
    pageTitle == null ? _barHeight : _barHeight + _titleRowHeight,
  );

  /// First name of the signed-in user: ambassador profile first, then the
  /// Google account (covers admins, who have no ambassador record).
  String _displayName(WidgetRef ref) {
    final ambassador = ref.watch(ambassadorStateProvider).ambassador;
    final fullName = ambassador?.fullName.trim() ?? '';
    if (fullName.isNotEmpty) return fullName.split(' ').first;
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final meta = user?.userMetadata;
      final metaName = (meta?['full_name'] ?? meta?['name']) as String?;
      if (metaName != null && metaName.trim().isNotEmpty) {
        return metaName.trim().split(' ').first;
      }
      final email = user?.email;
      if (email != null && email.contains('@')) return email.split('@').first;
    } catch (_) {}
    return '';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = _displayName(ref);
    final showName = MediaQuery.sizeOf(context).width >= 360;
    final VoidCallback? profileTap =
        onAvatarTap ??
        (profileEnabled ? () => context.push(AppRoutes.profile) : null);

    return Material(
      color: MaamoraColors.surface,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: MaamoraColors.disabledBg)),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: _barHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      // Tapping the brand goes back to Home (Accueil).
                      Semantics(
                        button: true,
                        label: context.tr('nav_home'),
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => context.go(AppRoutes.dashboard),
                          child: Text(
                            'Maamora',
                            style: GoogleFonts.tajawal(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      const _LanguageMenu(),
                      const SizedBox(width: 12),
                      _ProfileChip(
                        name: name,
                        showName: showName,
                        avatarUrl: avatarUrl,
                        onTap: profileTap,
                      ),
                    ],
                  ),
                ),
              ),
              if (pageTitle != null)
                SizedBox(
                  height: _titleRowHeight,
                  child: Row(
                    children: [
                      const SizedBox(width: 4),
                      IconButton(
                        // Localized tooltip; chevron points to the reading
                        // start (left in French, right in Arabic).
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        icon: Icon(
                          Directionality.of(context) == TextDirection.rtl
                              ? Icons.arrow_forward_ios_rounded
                              : Icons.arrow_back_ios_new_rounded,
                          size: 18,
                        ),
                        color: AppColors.secondary,
                        onPressed:
                            onBack ?? () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(
                        child: Text(
                          pageTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.tajawal(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Language dropdown (EN / AR) ─────────────────────────────────────────────

class _LanguageMenu extends ConsumerWidget {
  const _LanguageMenu();

  PopupMenuItem<String> _item(
    String code,
    String label,
    String short,
    String current,
  ) {
    final selected = current == code;
    return PopupMenuItem<String>(
      value: code,
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              short,
              style: GoogleFonts.tajawal(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.primary : AppColors.secondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.tajawal(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: AppColors.secondary,
              ),
            ),
          ),
          if (selected)
            const Icon(
              LucideIcons400.check,
              size: 18,
              color: AppColors.primary,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider).languageCode;
    return PopupMenuButton<String>(
      tooltip: context.tr('profile_language'),
      offset: const Offset(0, 46),
      color: MaamoraColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      onSelected: (code) => ref.read(localeProvider.notifier).set(Locale(code)),
      itemBuilder: (_) => [
        _item('fr', 'Français', 'FR', current),
        _item('ar', 'العربية', 'AR', current),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: MaamoraColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: MaamoraColors.borderStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons400.globe,
              size: 16,
              color: AppColors.secondary,
            ),
            const SizedBox(width: 8),
            Text(
              current.toUpperCase(),
              style: GoogleFonts.tajawal(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              LucideIcons400.chevronDown,
              size: 18,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Profile chip: orange avatar with initial + first name ───────────────────

class _ProfileChip extends StatelessWidget {
  final String name;
  final bool showName;
  final String? avatarUrl;
  final VoidCallback? onTap;

  const _ProfileChip({
    required this.name,
    required this.showName,
    required this.avatarUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty
        ? String.fromCharCode(name.runes.first).toUpperCase()
        : '';
    return Semantics(
      button: onTap != null,
      label: context.tr('nav_profile'),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  image: avatarUrl != null
                      ? DecorationImage(
                          // 36dp circle: decode at ~3x instead of the full photo.
                          image: ResizeImage(
                            NetworkImage(avatarUrl!),
                            width: 108,
                          ),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: avatarUrl != null
                    ? null
                    : (initial.isNotEmpty
                          ? Text(
                              initial,
                              style: GoogleFonts.tajawal(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: MaamoraColors.onPrimary,
                                height: 1.1,
                              ),
                            )
                          : const Icon(
                              LucideIcons400.user,
                              size: 20,
                              color: MaamoraColors.onPrimary,
                            )),
              ),
              if (showName && name.isNotEmpty) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 84),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.tajawal(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
