import 'package:lucide_icons_flutter/lucide_icons_400.dart';
import 'package:flutter/material.dart';
import '../../../shared/widgets/shared_app_bar.dart';
import '../../../shared/widgets/design_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/navigation/app_routes.dart';
import '../../../design_system/design_system.dart';
import '../../../core/l10n/app_strings.dart';

const Color _background = MaamoraColors.scaffold;
const Color _surface = MaamoraColors.surface;
const Color _onBackground = MaamoraColors.textPrimary;
const Color _onSurfaceVariant = MaamoraColors.textSecondary;
const Color _cardBorder = MaamoraColors.border;
const Color _errorColor = MaamoraColors.danger;
const Color _success = MaamoraColors.success;

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: SharedAppBar(
        pageTitle: context.tr('ad_profile_title'),
        profileEnabled: false,
      ),
      body: const SafeArea(child: AdminProfileContent()),
    );
  }
}

/// Widget autonome contenant toute la logique de chargement et d'affichage
/// du profil admin. Utilisable dans un Scaffold complet ou dans un modal sheet.
class AdminProfileContent extends StatefulWidget {
  const AdminProfileContent({super.key});

  @override
  State<AdminProfileContent> createState() => _AdminProfileContentState();
}

class _AdminProfileContentState extends State<AdminProfileContent> {
  bool _isLoading = true;
  String? _errorMessage;

  String? _fullName;
  bool _isActive = false;
  String? _createdAt;
  String? _email;

  @override
  void initState() {
    super.initState();
    _fetchAdminData();
  }

  Future<void> _fetchAdminData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        throw Exception(context.tr('ad_not_connected'));
      }

      _email = user.email;

      final response = await Supabase.instance.client
          .from('admins')
          .select('full_name, is_active, created_at')
          .eq('id', user.id)
          .single();

      setState(() {
        _fullName = response['full_name'];
        _isActive = response['is_active'] ?? false;
        _createdAt = response['created_at'];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Erreur fetch admin profile: $e');
      setState(() {
        _errorMessage = context.tr('ad_profile_err');
        _isLoading = false;
      });
    }
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          context.tr('profile_logout'),
          style: GoogleFonts.tajawal(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _onBackground,
          ),
        ),
        content: Text(
          context.tr('ad_logout_confirm'),
          style: GoogleFonts.tajawal(fontSize: 14, color: _onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              ctx.tr('common_cancel'),
              style: GoogleFonts.tajawal(
                color: _onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _performLogout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _errorColor,
              foregroundColor: MaamoraColors.onPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              ctx.tr('profile_logout'),
              style: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _performLogout() async {
    try {
      if (!kIsWeb) {
        final googleSignIn = GoogleSignIn();
        if (await googleSignIn.isSignedIn()) {
          await googleSignIn.signOut();
        }
      }
      await Supabase.instance.client.auth.signOut();
      if (mounted) {
        context.go(AppRoutes.login);
      }
    } catch (e) {
      debugPrint('[AdminProfile] logout error: $e');
      if (mounted) {
        MaamoraToast.error(context, context.tr('ad_logout_failed'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Padding(padding: EdgeInsets.all(48), child: AppLoader());
    }

    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(MaamoraSpacing.screen),
        child: MaamoraErrorState(
          title: _errorMessage!,
          onRetry: _fetchAdminData,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          // Avatar
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: MaamoraColors.border,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              LucideIcons400.user,
              size: 48,
              color: MaamoraColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _fullName ?? context.tr('ad_role_admin'),
            style: GoogleFonts.tajawal(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: _onBackground,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _isActive
                  ? _success.withValues(alpha: 0.1)
                  : _errorColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isActive
                      ? LucideIcons400.circleCheck
                      : LucideIcons400.circleX,
                  size: 14,
                  color: _isActive ? _success : _errorColor,
                ),
                const SizedBox(width: 4),
                Text(
                  _isActive
                      ? context.tr('ad_active')
                      : context.tr('ad_inactive'),
                  style: GoogleFonts.tajawal(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _isActive ? _success : _errorColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Infos
          Container(
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _cardBorder),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('ad_profile_info'),
                  style: GoogleFonts.tajawal(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _onBackground,
                  ),
                ),
                const Divider(color: MaamoraColors.surfaceLow, height: 24),
                _InfoRow(
                  icon: LucideIcons400.mail,
                  label: context.tr('ad_email'),
                  value: _email ?? context.tr('ad_not_set'),
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  icon: LucideIcons400.calendar,
                  label: context.tr('ad_created_on'),
                  value: _createdAt != null
                      ? _createdAt!.substring(0, 10)
                      : context.tr('common_na'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Logout
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _confirmLogout,
              icon: const Icon(LucideIcons400.logOut, size: 20),
              label: Text(
                context.tr('profile_logout'),
                style: GoogleFonts.tajawal(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _errorColor,
                side: const BorderSide(color: _errorColor),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: _onSurfaceVariant),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.tajawal(
                fontSize: 12,
                color: _onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.tajawal(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: _onBackground,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
