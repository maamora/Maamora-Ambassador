import 'package:lucide_icons_flutter/lucide_icons_400.dart';
import 'package:flutter/material.dart';
import '../../../shared/widgets/design_kit.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/admin_status_badge.dart';
import '../../../design_system/design_system.dart';
import '../../../core/l10n/app_strings.dart';

// ── Design tokens ──────────────────────────────────────────────────────────
const Color _primary = MaamoraColors.primary;
const Color _background = MaamoraColors.scaffold;
const Color _surface = MaamoraColors.surface;
const Color _onBackground = MaamoraColors.textPrimary;
const Color _onSurfaceVariant = MaamoraColors.textSecondary;
const Color _cardBorder = MaamoraColors.border;
const Color _orangeLight = MaamoraColors.primarySoft;
const Color _whatsappGreen = MaamoraColors.whatsapp;

// ── Modèle de données ──────────────────────────────────────────────────────
class _InviteCode {
  final String code;
  final String status; // unused | used | expired | revoked
  final DateTime createdAt;
  final DateTime? expiresAt;
  final DateTime? usedAt;

  const _InviteCode({
    required this.code,
    required this.status,
    required this.createdAt,
    this.expiresAt,
    this.usedAt,
  });

  factory _InviteCode.fromMap(Map<String, dynamic> map) {
    final expiresAt = map['expires_at'] != null
        ? DateTime.tryParse(map['expires_at'] as String)
        : null;
    // Statut effectif : un code encore « unused » en base mais dont la date
    // d'expiration est passée doit s'afficher comme EXPIRÉ (et non Disponible).
    var status = map['status'] as String? ?? 'unused';
    if (status == 'unused' &&
        expiresAt != null &&
        expiresAt.isBefore(DateTime.now())) {
      status = 'expired';
    }
    return _InviteCode(
      code: map['code'] as String,
      status: status,
      createdAt: DateTime.parse(map['created_at'] as String),
      expiresAt: expiresAt,
      usedAt: map['used_at'] != null
          ? DateTime.tryParse(map['used_at'] as String)
          : null,
    );
  }
}

class AdminInviteAmbassadorScreen extends StatefulWidget {
  const AdminInviteAmbassadorScreen({super.key});

  @override
  State<AdminInviteAmbassadorScreen> createState() =>
      _AdminInviteAmbassadorScreenState();
}

class _AdminInviteAmbassadorScreenState
    extends State<AdminInviteAmbassadorScreen> {
  final _cityController =
      TextEditingController(); // visuel uniquement, non envoyé en DB
  DateTime? _selectedExpiry;
  String? _generatedCode;
  bool _isGenerating = false;

  List<_InviteCode> _invites = [];
  bool _isLoadingInvites = true;
  String? _invitesError;

  @override
  void initState() {
    super.initState();
    _fetchInvites();
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  String get _generatedLink =>
      'https://maamora.app/join/${_generatedCode ?? ''}';

  // ── Récupération de la liste des invitations ────────────────────────────
  Future<void> _fetchInvites() async {
    setState(() {
      _isLoadingInvites = true;
      _invitesError = null;
    });
    try {
      final adminId = Supabase.instance.client.auth.currentUser!.id;
      final response = await Supabase.instance.client
          .from('invite_codes')
          .select('code, status, created_at, expires_at, used_at')
          .eq('created_by_admin_id', adminId)
          .order('created_at', ascending: false);

      final list = (response as List)
          .map((e) => _InviteCode.fromMap(e as Map<String, dynamic>))
          .toList();

      // Les codes encore utilisables d'abord, les expirés/utilisés en bas.
      int rank(_InviteCode i) => switch (i.status) {
        'unused' => 0,
        'used' => 1,
        _ => 2, // expired, revoked
      };
      list.sort((a, b) {
        final r = rank(a).compareTo(rank(b));
        if (r != 0) return r;
        return b.createdAt.compareTo(a.createdAt);
      });

      if (mounted) {
        setState(() {
          _invites = list;
          _isLoadingInvites = false;
        });
      }
    } catch (e) {
      debugPrint('[AdminInvite] fetchInvites error: $e');
      if (mounted) {
        setState(() {
          _invitesError = context.tr(
            'ad_inv_load_err',
            args: {'e': e.toString()},
          );
          _isLoadingInvites = false;
        });
      }
    }
  }

  // ── Génération d'un nouveau code ────────────────────────────────────────
  Future<void> _generate() async {
    setState(() {
      _isGenerating = true;
      _generatedCode = null;
    });

    try {
      final response = await Supabase.instance.client.rpc(
        'admin_create_invite_code',
        params: {
          'p_expires_at': _selectedExpiry?.toIso8601String(),
          'p_city': _cityController.text.trim().isNotEmpty
              ? _cityController.text.trim()
              : null,
        },
      );

      final generatedCode = response as String;

      if (mounted) {
        setState(() {
          _generatedCode = generatedCode;
          _isGenerating = false;
        });
        // Rafraîchir la liste
        _fetchInvites();
      }
    } catch (e) {
      debugPrint('[AdminInvite] generate error: $e');
      if (mounted) {
        setState(() => _isGenerating = false);
        MaamoraToast.error(
          context,
          context.tr('ad_inv_gen_err', args: {'e': e.toString()}),
        );
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedExpiry = picked);
    }
  }

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: _generatedCode ?? ''));
    HapticFeedback.lightImpact();
    MaamoraToast.success(context, context.tr('share_copied_clipboard'));
  }

  void _copyLink() {
    Clipboard.setData(ClipboardData(text: _generatedLink));
    HapticFeedback.lightImpact();
    MaamoraToast.success(context, context.tr('share_copied_clipboard'));
  }

  void _shareWhatsApp() {
    // Partage du CODE via un message texte
    // TODO: brancher url_launcher avec le lien WhatsApp
    MaamoraToast.info(
      context,
      context.tr('ad_code_share', args: {'code': _generatedCode ?? ''}),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        // Pull-to-refresh reloads the invite list (status computed on read).
        child: RefreshIndicator(
          color: _primary,
          onRefresh: _fetchInvites,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: MaamoraSpacing.lg,
              vertical: MaamoraSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildForm(),
                const SizedBox(height: 16),
                _buildGenerateButton(),
                if (_generatedCode != null) ...[
                  const SizedBox(height: 20),
                  _buildGeneratedLinkSection(),
                ],
                const SizedBox(height: 24),
                _buildPastInvitesSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('ad_invite'),
          style: GoogleFonts.tajawal(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _onBackground,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.tr('ad_inv_sub'),
          style: GoogleFonts.tajawal(fontSize: 13, color: _onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ville (optionnel, visuel uniquement — non envoyé en DB)
          Text(
            context.tr('ad_city_lbl'),
            style: GoogleFonts.tajawal(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _onBackground,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _cityController,
            decoration: InputDecoration(
              hintText: context.tr('ad_city_hint'),
              hintStyle: GoogleFonts.tajawal(color: _onSurfaceVariant),
              filled: true,
              fillColor: MaamoraColors.creamIntense,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            style: GoogleFonts.tajawal(fontSize: 14, color: _onBackground),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('ad_note_local'),
            style: GoogleFonts.tajawal(fontSize: 11, color: _onSurfaceVariant),
          ),
          const SizedBox(height: 16),

          // Date d'expiration (optionnel)
          Text(
            context.tr('ad_expiry_lbl'),
            style: GoogleFonts.tajawal(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _onBackground,
            ),
          ),
          const SizedBox(height: 8),
          MaamoraTappable(
            onTap: _pickDate,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: MaamoraColors.creamIntense,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _selectedExpiry != null
                          ? '${_selectedExpiry!.day}/${_selectedExpiry!.month}/${_selectedExpiry!.year}'
                          : context.tr('ad_pick_date'),
                      style: GoogleFonts.tajawal(
                        fontSize: 14,
                        color: _selectedExpiry != null
                            ? _onBackground
                            : _onSurfaceVariant,
                      ),
                    ),
                  ),
                  const Icon(
                    LucideIcons400.calendar,
                    size: 18,
                    color: _onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenerateButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _isGenerating ? null : _generate,
        icon: _isGenerating
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: MaamoraColors.onPrimary,
                  strokeWidth: 2,
                ),
              )
            : const Icon(
                LucideIcons400.link,
                color: MaamoraColors.onPrimary,
                size: 20,
              ),
        label: Text(
          _isGenerating
              ? context.tr('ad_generating')
              : context.tr('ad_gen_btn'),
          style: GoogleFonts.tajawal(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: MaamoraColors.onPrimary,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: MaamoraColors.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildGeneratedLinkSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _orangeLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MaamoraColors.peach),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons400.circleCheck, color: _primary, size: 18),
              const SizedBox(width: MaamoraSpacing.sm),
              Flexible(
                child: Text(
                  context.tr('ad_code_generated'),
                  style: GoogleFonts.tajawal(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: MaamoraColors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Code seul (à communiquer à l'ambassadeur)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _primary, width: 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _generatedCode ?? '',
                  style: GoogleFonts.tajawal(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: _primary,
                  ),
                ),
                const SizedBox(width: 12),
                MaamoraIconAction(
                  label: context.tr('common_copy'),
                  onPressed: _copyCode,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _orangeLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      LucideIcons400.copy,
                      color: _primary,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Lien complet (pour partage)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _cardBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _generatedLink,
                    style: GoogleFonts.tajawal(
                      fontSize: 12,
                      color: _onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                MaamoraIconAction(
                  label: context.tr('common_copy'),
                  onPressed: _copyLink,
                  child: const Icon(
                    LucideIcons400.copy,
                    color: _onSurfaceVariant,
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Bouton partager WhatsApp
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  icon: LucideIcons400.copy,
                  label: context.tr('ad_copy_code'),
                  onTap: _copyCode,
                  outlined: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionButton(
                  icon: LucideIcons400.send,
                  label: context.tr('common_share'),
                  onTap: _shareWhatsApp,
                  color: _whatsappGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPastInvitesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('ad_inv_sent'),
                style: GoogleFonts.tajawal(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _onBackground,
                ),
              ),
            ),
            if (!_isLoadingInvites)
              MaamoraIconAction(
                label: context.tr('common_refresh'),
                onPressed: _fetchInvites,
                child: const Icon(
                  LucideIcons400.refreshCw,
                  size: 20,
                  color: _onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        if (!_isLoadingInvites && _invitesError == null)
          Text(
            context.tr('ad_inv_count', args: {'n': '${_invites.length}'}),
            style: GoogleFonts.tajawal(fontSize: 12, color: _onSurfaceVariant),
          ),
        const SizedBox(height: 12),
        if (_isLoadingInvites)
          const AppSkeletonList(count: 3)
        else if (_invitesError != null)
          MaamoraErrorState(title: _invitesError!, onRetry: _fetchInvites)
        else if (_invites.isEmpty)
          MaamoraEmptyState(
            icon: LucideIcons400.mail,
            title: context.tr('ad_inv_empty'),
          )
        else
          // Order from _fetchInvites is kept as-is (active codes first).
          ..._invites.map(
            (inv) => Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: MaamoraSpacing.sm,
              ),
              child: _InviteCodeRow(invite: inv),
            ),
          ),
      ],
    );
  }
}

// ── Internal widgets ──────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool outlined;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.outlined = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? _primary;
    if (outlined) {
      return OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(
          label,
          style: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: resolvedColor,
          side: BorderSide(color: resolvedColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
      );
    }
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: MaamoraColors.onPrimary, size: 16),
      label: Text(
        label,
        style: GoogleFonts.tajawal(
          fontWeight: FontWeight.w700,
          color: MaamoraColors.onPrimary,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: resolvedColor,
        foregroundColor: MaamoraColors.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}

String _formatDate(BuildContext context, DateTime dt) {
  final now = DateTime.now();
  final diff = now.difference(dt);
  if (diff.inDays == 0) {
    return context.tr(
      'common_today_time',
      args: {
        'time':
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
      },
    );
  }
  if (diff.inDays == 1) {
    return context.tr(
      'ad_yesterday',
      args: {
        'time':
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
      },
    );
  }
  return '${dt.day}/${dt.month}/${dt.year}';
}

class _InviteCodeRow extends StatelessWidget {
  final _InviteCode invite;
  const _InviteCodeRow({required this.invite});

  void _copyCode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: invite.code));
    HapticFeedback.lightImpact();
    MaamoraToast.success(
      context,
      context.tr('ad_code_copied', args: {'code': invite.code}),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _surface,
      borderRadius: MaamoraRadius.inputR,
      child: InkWell(
        onTap: () => _copyCode(context),
        borderRadius: MaamoraRadius.inputR,
        child: Container(
          padding: const EdgeInsets.all(MaamoraSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: MaamoraRadius.inputR,
            border: Border.all(color: _cardBorder),
          ),
          child: Row(
            children: [
              // Code
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            invite.code,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.ltr,
                            style: GoogleFonts.tajawal(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: MaamoraColors.primaryText,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: MaamoraSpacing.sm),
                        const ExcludeSemantics(
                          child: Icon(
                            LucideIcons400.copy,
                            size: 14,
                            color: _onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr(
                        'ad_created_date',
                        args: {'date': _formatDate(context, invite.createdAt)},
                      ),
                      style: GoogleFonts.tajawal(
                        fontSize: 11,
                        color: _onSurfaceVariant,
                      ),
                    ),
                    if (invite.expiresAt != null)
                      Text(
                        context.tr(
                          'ad_expires_date',
                          args: {
                            'date':
                                '${invite.expiresAt!.day}/${invite.expiresAt!.month}/${invite.expiresAt!.year}',
                          },
                        ),
                        style: GoogleFonts.tajawal(
                          fontSize: 11,
                          color: _onSurfaceVariant,
                        ),
                      )
                    else
                      Text(
                        context.tr('ad_no_expiry'),
                        style: GoogleFonts.tajawal(
                          fontSize: 11,
                          color: _onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: MaamoraSpacing.md),
              AdminStatusBadge(status: invite.status),
            ],
          ),
        ),
      ),
    );
  }
}
