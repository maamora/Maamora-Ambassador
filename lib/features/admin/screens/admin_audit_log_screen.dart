import 'package:lucide_icons_flutter/lucide_icons_400.dart';
import 'package:flutter/material.dart';
import '../../../shared/design/app_motion.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../design_system/design_system.dart';
import '../../../core/l10n/app_strings.dart';

// ── Design tokens ──────────────────────────────────────────────────────────
const Color _primary = MaamoraColors.primary;
const Color _background = MaamoraColors.scaffold;
const Color _surface = MaamoraColors.surface;
const Color _onBackground = MaamoraColors.textPrimary;
const Color _onSurfaceVariant = MaamoraColors.textSecondary;
const Color _cardBorder = MaamoraColors.border;

class AdminAuditLogScreen extends StatefulWidget {
  const AdminAuditLogScreen({super.key});

  @override
  State<AdminAuditLogScreen> createState() => _AdminAuditLogScreenState();
}

class _AdminAuditLogScreenState extends State<AdminAuditLogScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _logs = [];

  @override
  void initState() {
    super.initState();
    _fetchLogs();
  }

  Map<String, String> _targetNames = {};

  Future<void> _fetchLogs() async {
    // Read before any await (no BuildContext across async gaps).
    final fallbackAmb = context.tr('ad_fallback_amb');
    final fallbackGroup = context.tr('ad_fallback_group');
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await Supabase.instance.client
          .from('admin_audit_log')
          .select(
            'id, action, target_type, target_id, metadata, created_at, admins(full_name)',
          )
          .order('created_at', ascending: false)
          .limit(50);

      // Fetch target names
      final ambassadorIds = <String>{};
      final groupIds = <String>{};
      for (final row in (response as List)) {
        final type = row['target_type'] as String?;
        final id = row['target_id'] as String?;
        if (id != null) {
          if (type == 'ambassador') ambassadorIds.add(id);
          if (type == 'deal_group') groupIds.add(id);
        }
      }

      final newNames = <String, String>{};
      if (ambassadorIds.isNotEmpty) {
        final ambResp = await Supabase.instance.client
            .from('ambassadors')
            .select('id, full_name')
            .inFilter('id', ambassadorIds.toList());
        for (final a in ambResp) {
          newNames[a['id']] = a['full_name'] as String? ?? fallbackAmb;
        }
      }
      if (groupIds.isNotEmpty) {
        final grpResp = await Supabase.instance.client
            .from('deal_groups')
            .select('id, product_name')
            .inFilter('id', groupIds.toList());
        for (final g in grpResp) {
          newNames[g['id']] = g['product_name'] as String? ?? fallbackGroup;
        }
      }

      if (mounted) {
        setState(() {
          _targetNames = newNames;
          _logs = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = context.tr('ad_log_err', args: {'e': e.toString()});
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(MaamoraSpacing.lg),
        child: MaamoraSkeletonList(count: 6, trailing: false),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(MaamoraSpacing.screen),
          child: MaamoraErrorState(title: _errorMessage!, onRetry: _fetchLogs),
        ),
      );
    }

    if (_logs.isEmpty) {
      return RefreshIndicator(
        color: _primary,
        onRefresh: _fetchLogs,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(MaamoraSpacing.lg),
          children: [
            MaamoraEmptyState(
              icon: LucideIcons400.history,
              title: context.tr('ad_log_empty'),
            ),
          ],
        ),
      );
    }

    // Chronological order from the query is kept as-is.
    return RefreshIndicator(
      color: _primary,
      onRefresh: _fetchLogs,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: MaamoraSpacing.lg,
          vertical: MaamoraSpacing.md,
        ),
        itemCount: _logs.length,
        separatorBuilder: (context, index) =>
            const SizedBox(height: MaamoraSpacing.sm),
        itemBuilder: (context, i) {
          final entry = _logs[i];
          final targetId = entry['target_id'] as String?;
          final targetName = targetId != null ? _targetNames[targetId] : null;
          return _AuditEntryRow(
            entryData: entry,
            targetName: targetName,
          ).enter(context, index: i < 8 ? i : 0);
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('ad_log_title'),
            style: GoogleFonts.tajawal(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: _onBackground,
            ),
          ),
          if (!_isLoading)
            Text(
              context.tr('ad_log_count', args: {'n': '${_logs.length}'}),
              style: GoogleFonts.tajawal(
                fontSize: 13,
                color: _onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

// ── Audit Entry Row ───────────────────────────────────────────────────────

class _AuditEntryRow extends StatelessWidget {
  final Map<String, dynamic> entryData;
  final String? targetName;
  const _AuditEntryRow({required this.entryData, this.targetName});

  void _showInfoDialog(BuildContext context, Map<String, dynamic> metadata) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          context.tr('ad_details'),
          style: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: metadata.entries
                .map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${e.key}: ${e.value}',
                      style: GoogleFonts.tajawal(fontSize: 14),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('ad_close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Parse data
    final action =
        entryData['action'] as String? ?? context.tr('ad_act_unknown');
    final targetType = entryData['target_type'] as String? ?? '';
    final metadata = entryData['metadata'] as Map<String, dynamic>? ?? {};

    // Map icons and readable action names based on action code
    IconData icon = LucideIcons400.info;
    String actionLabel = action;

    if (action == 'set_ambassador_status' || action == 'accept_ambassador') {
      if (metadata['status'] == 'active' || action == 'accept_ambassador') {
        icon = LucideIcons400.userPlus;
        actionLabel = context.tr('ad_act_accepted');
      } else if (metadata['status'] == 'rejected') {
        icon = LucideIcons400.userMinus;
        actionLabel = context.tr('ad_act_refused');
      } else if (metadata['status'] == 'paused') {
        icon = LucideIcons400.ban;
        actionLabel = context.tr('ad_act_suspended');
      } else {
        icon = LucideIcons400.user;
        actionLabel = context.tr('ad_act_status');
      }
    } else if (action == 'assign_commission') {
      icon = LucideIcons400.banknote;
      actionLabel = context.tr('ad_act_commission');
    } else if (action == 'create_invite_code') {
      icon = LucideIcons400.link;
      actionLabel = context.tr('ad_act_invite');
    } else if (action == 'revoke_invite_code') {
      icon = LucideIcons400.unlink;
      actionLabel = context.tr('ad_act_revoke');
    } else if (action == 'admin_set_group_members') {
      icon = LucideIcons400.wrench;
      actionLabel = context.tr('ad_act_counter');
    } else if (action == 'create_payout') {
      icon = LucideIcons400.banknote;
      actionLabel = context.tr('ad_act_payment');
    }

    String target = targetType;
    if (targetType == 'ambassador' && targetName != null) {
      target = '👤 $targetName';
    } else if (targetType == 'deal_group' && targetName != null) {
      target = '📦 $targetName';
    } else if (targetType == 'invite_code') {
      target = context.tr('ad_target_invite');
    }

    String detailText = '';

    // Formatting details according to mapping
    if (action == 'set_ambassador_status') {
      if (metadata['status'] == 'active') {
        detailText = context.tr('ad_act_status_changed');
      } else if (metadata['status'] == 'rejected' ||
          metadata['status'] == 'paused') {
        detailText = '${context.tr('ad_reason_col')} ${metadata['reason']}';
      }
    } else if (action == 'assign_commission') {
      detailText = context.tr(
        'ad_commission_done',
        args: {'n': '${metadata['amount'] ?? metadata['montant']}'},
      );
    } else if (action == 'create_invite_code') {
      detailText =
          '${context.tr('ad_city_col')} ${metadata['city']} • ${context.tr('ad_expires_col')} ${metadata['expires_at']}';
    } else if (action == 'revoke_invite_code') {
      detailText = '${context.tr('ad_code_col')} ${metadata['code']}';
    } else if (action == 'admin_set_group_members') {
      detailText = '${metadata['old_count']} → ${metadata['new_count']}';
    } else if (action == 'create_payout') {
      if (metadata.containsKey('method')) {
        detailText += '${context.tr('ad_method_col')} ${metadata['method']} ';
      }
      if (metadata.containsKey('reference') && metadata['reference'] != null) {
        detailText += '${context.tr('ad_ref_col')} ${metadata['reference']} ';
      }
      if (metadata.containsKey('amount')) {
        detailText += '${context.tr('ad_amount_col')} ${metadata['amount']} DH';
      }
    }

    detailText = detailText.trim();

    String formattedDate = '';
    if (entryData['created_at'] != null) {
      final date = DateTime.tryParse(entryData['created_at']);
      if (date != null) {
        formattedDate =
            "${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: MaamoraColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: _primary, size: 18),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        actionLabel,
                        style: GoogleFonts.tajawal(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _onBackground,
                        ),
                      ),
                    ),
                    if (metadata.isNotEmpty)
                      MaamoraIconAction(
                        label: context.tr('ad_details'),
                        onPressed: () => _showInfoDialog(context, metadata),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            LucideIcons400.info,
                            size: 16,
                            color: _primary,
                          ),
                        ),
                      ),
                    Text(
                      formattedDate,
                      style: GoogleFonts.tajawal(
                        fontSize: 11,
                        color: _onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  target,
                  style: GoogleFonts.tajawal(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _primary,
                  ),
                ),
                if (detailText.isNotEmpty)
                  Text(
                    detailText,
                    style: GoogleFonts.tajawal(
                      fontSize: 12,
                      color: _onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
