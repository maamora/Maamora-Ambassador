import 'package:flutter/material.dart';
import '../../../shared/design/app_motion.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/admin_status_badge.dart';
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

class AdminCommissionsScreen extends StatefulWidget {
  const AdminCommissionsScreen({super.key});

  @override
  State<AdminCommissionsScreen> createState() => _AdminCommissionsScreenState();
}

class _AdminCommissionsScreenState extends State<AdminCommissionsScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _payouts = [];
  double _totalPaid = 0.0;
  double _totalPending = 0.0;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final client = Supabase.instance.client;

      // Fetch payouts for the list
      final payoutsResponse = await client
          .from('payouts')
          .select('*, ambassadors(full_name)')
          .order('created_at', ascending: false);

      // Fetch commissions for the totals
      final commissionsResponse = await client
          .from('commissions')
          .select('amount, status');

      double totalPaid = 0;
      double totalPending = 0;

      for (var c in (commissionsResponse as List)) {
        final amount = (c['amount'] as num?)?.toDouble() ?? 0.0;
        final status = c['status'] as String?;
        if (status == 'paid') {
          totalPaid += amount;
        } else if (status == 'payable' || status == 'pending') {
          totalPending += amount;
        }
      }

      setState(() {
        _payouts = List<Map<String, dynamic>>.from(payoutsResponse);
        _totalPaid = totalPaid;
        _totalPending = totalPending;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = context.tr('ad_comm_load_err');
        _isLoading = false;
      });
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
            _buildHeader(_totalPaid, _totalPending),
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
        child: MaamoraSkeletonList(count: 4),
      );
    }
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(MaamoraSpacing.screen),
          child: MaamoraErrorState(title: _errorMessage!, onRetry: _fetchData),
        ),
      );
    }

    if (_payouts.isEmpty) {
      return RefreshIndicator(
        color: _primary,
        onRefresh: _fetchData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(MaamoraSpacing.lg),
          children: [
            MaamoraEmptyState(
              icon: MaamoraIcons.payments,
              title: context.tr('ad_pay_empty'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _primary,
      onRefresh: _fetchData,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: MaamoraSpacing.lg,
          vertical: MaamoraSpacing.md,
        ),
        itemCount: _payouts.length,
        separatorBuilder: (context, index) =>
            const SizedBox(height: MaamoraSpacing.sm),
        itemBuilder: (context, i) {
          final p = _payouts[i];
          return _PayoutRow(payoutData: p).enter(context, index: i < 8 ? i : 0);
        },
      ),
    );
  }

  Widget _buildHeader(double totalPaid, double totalPending) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('ad_comm_title'),
            style: GoogleFonts.tajawal(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _onBackground,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryChip(
                  label: context.tr('ad_paid_total'),
                  value: '${totalPaid.toStringAsFixed(0)} DH',
                  color: MaamoraColors.success,
                  bgColor: MaamoraColors.successSoft,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryChip(
                  label: context.tr('ad_pending'),
                  value: '${totalPending.toStringAsFixed(0)} DH',
                  color: MaamoraColors.warningDeep,
                  bgColor: MaamoraColors.warningSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bgColor;

  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.tajawal(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.tajawal(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Payout Row ────────────────────────────────────────────────────────

class _PayoutRow extends StatelessWidget {
  final Map<String, dynamic> payoutData;
  const _PayoutRow({required this.payoutData});

  @override
  Widget build(BuildContext context) {
    final ambassadorName =
        (payoutData['ambassadors'] != null
            ? payoutData['ambassadors']['full_name'] as String?
            : null) ??
        context.tr('ad_unknown_name');
    final parts = ambassadorName.split(' ');
    String initials = '';
    if (parts.isNotEmpty && parts[0].isNotEmpty) {
      initials += parts[0][0].toUpperCase();
    }
    if (parts.length > 1 && parts[1].isNotEmpty) {
      initials += parts[1][0].toUpperCase();
    }

    final method = payoutData['method'] == 'bank'
        ? context.tr('wallet_tx_bank')
        : context.tr('wallet_tx_cash');
    final ref = payoutData['reference'] != null
        ? ' - ${payoutData['reference']}'
        : '';
    final details = '$method$ref';

    final amount = (payoutData['amount'] as num?)?.toDouble() ?? 0.0;
    final status = payoutData['status'] as String? ?? 'pending';

    String formattedDate = '';
    if (payoutData['created_at'] != null) {
      final date = DateTime.tryParse(payoutData['created_at']);
      if (date != null) {
        formattedDate = "${date.day}/${date.month}/${date.year}";
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _cardBorder),
        boxShadow: MaamoraShadows.soft,
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 20,
            backgroundColor: MaamoraColors.border,
            child: Text(
              initials,
              style: GoogleFonts.tajawal(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: _onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ambassadorName,
                  style: GoogleFonts.tajawal(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _onBackground,
                  ),
                ),
                Text(
                  details,
                  style: GoogleFonts.tajawal(
                    fontSize: 12,
                    color: _onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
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
          ),
          const SizedBox(width: 8),
          // Amount + status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${amount.toStringAsFixed(0)} DH',
                style: GoogleFonts.tajawal(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _primary,
                ),
              ),
              const SizedBox(height: 4),
              AdminStatusBadge(status: status),
            ],
          ),
        ],
      ),
    );
  }
}
