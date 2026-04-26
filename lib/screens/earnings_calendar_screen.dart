import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/earnings_calendar.dart';
import '../services/api_service.dart';

class EarningsCalendarScreen extends StatefulWidget {
  const EarningsCalendarScreen({super.key});

  @override
  State<EarningsCalendarScreen> createState() => _EarningsCalendarScreenState();
}

class _EarningsCalendarScreenState extends State<EarningsCalendarScreen> {
  List<EarningsEvent> _events = [];
  bool _isLoading = false;
  String? _error;

  static final _dateFmt = DateFormat('MMM d, yyyy');
  static final _shortDateFmt = DateFormat('MMM d');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final events = await ApiService.getEarningsCalendar();
      setState(() {
        _events = events;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Map<String, List<EarningsEvent>> _groupByDate() {
    final grouped = <String, List<EarningsEvent>>{};
    for (final event in _events) {
      grouped.putIfAbsent(event.earningsDate, () => []).add(event);
    }
    return grouped;
  }

  String _formatDateHeader(String isoDate) {
    final date = DateTime.parse(isoDate);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    final diff = d.difference(today).inDays;
    if (diff == 0) return 'Today — ${_dateFmt.format(date)}';
    if (diff == 1) return 'Tomorrow — ${_dateFmt.format(date)}';
    return '${DateFormat('EEEE').format(date)} — ${_dateFmt.format(date)}';
  }

  String _daysAway(String isoDate) {
    final date = DateTime.parse(isoDate);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    final diff = d.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    return 'In $diff days';
  }

  Color _badgeColor(String isoDate) {
    final date = DateTime.parse(isoDate);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = DateTime(date.year, date.month, date.day).difference(today).inDays;
    if (diff == 0) return const Color(0xFF10B981);
    if (diff <= 3) return const Color(0xFFF59E0B);
    return const Color(0xFF667EEA);
  }

  String _formatRevenue(double rev) {
    if (rev >= 1e9) return '\$${(rev / 1e9).toStringAsFixed(2)}B';
    if (rev >= 1e6) return '\$${(rev / 1e6).toStringAsFixed(1)}M';
    return '\$${rev.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final endDate = now.add(const Duration(days: 21));
    final rangeLabel =
        '${_shortDateFmt.format(now)} – ${_dateFmt.format(endDate)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(rangeLabel),
        const SizedBox(height: 24),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildHeader(String rangeLabel) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Earnings Calendar',
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1A1D29),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                rangeLabel,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: const Color(0xFF6B7280),
                ),
              ),
            ],
          ),
        ),
        _buildEventCount(),
        const SizedBox(width: 12),
        _buildRefreshButton(),
      ],
    );
  }

  Widget _buildEventCount() {
    if (_isLoading || _events.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF667EEA), width: 1),
      ),
      child: Text(
        '${_events.length} report${_events.length == 1 ? '' : 's'}',
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF667EEA),
        ),
      ),
    );
  }

  Widget _buildRefreshButton() {
    return ElevatedButton.icon(
      onPressed: _isLoading ? null : _load,
      icon: _isLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.refresh, size: 18),
      label: Text(
        _isLoading ? 'Loading...' : 'Refresh',
        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF667EEA),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        elevation: 0,
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF667EEA)),
      );
    }

    if (_error != null) {
      return _buildErrorState();
    }

    if (_events.isEmpty) {
      return _buildEmptyState();
    }

    final grouped = _groupByDate();
    final dates = grouped.keys.toList()..sort();

    return ListView.builder(
      itemCount: dates.length,
      itemBuilder: (context, i) {
        final date = dates[i];
        final dayEvents = grouped[date]!;
        return _buildDateSection(date, dayEvents);
      },
    );
  }

  Widget _buildDateSection(String isoDate, List<EarningsEvent> events) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDateHeader(isoDate),
          const SizedBox(height: 12),
          ...events.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildEventCard(e),
              )),
        ],
      ),
    );
  }

  Widget _buildDateHeader(String isoDate) {
    final badge = _daysAway(isoDate);
    final color = _badgeColor(isoDate);
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          _formatDateHeader(isoDate),
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1A1D29),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            badge,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEventCard(EarningsEvent event) {
    final hasDateRange = event.earningsDateEnd != null;
    final badgeColor = _badgeColor(event.earningsDate);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            spreadRadius: 0,
            offset: Offset(0, 2),
          ),
        ],
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Row(
        children: [
          _buildTickerChip(event.symbol, badgeColor),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.stockName,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1A1D29),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (hasDateRange) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Expected: ${_shortDateFmt.format(DateTime.parse(event.earningsDate))} – ${_shortDateFmt.format(DateTime.parse(event.earningsDateEnd!))}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildEstimates(event),
        ],
      ),
    );
  }

  Widget _buildTickerChip(String symbol, Color color) {
    return Container(
      width: 72,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Text(
        symbol,
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildEstimates(EarningsEvent event) {
    final hasEps = event.epsEstimate != null;
    final hasRev = event.revenueEstimate != null;

    if (!hasEps && !hasRev) {
      return Text(
        'Est. N/A',
        style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9CA3AF)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (hasEps)
          _buildEstimateChip(
            'EPS',
            event.epsEstimate! >= 0
                ? '\$${event.epsEstimate!.toStringAsFixed(2)}'
                : '-\$${event.epsEstimate!.abs().toStringAsFixed(2)}',
            const Color(0xFF10B981),
          ),
        if (hasEps && hasRev) const SizedBox(height: 4),
        if (hasRev)
          _buildEstimateChip(
            'Rev',
            _formatRevenue(event.revenueEstimate!),
            const Color(0xFF667EEA),
          ),
      ],
    );
  }

  Widget _buildEstimateChip(String label, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: GoogleFonts.inter(
            fontSize: 11,
            color: const Color(0xFF6B7280),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4FF),
              borderRadius: BorderRadius.circular(50),
            ),
            child: const Icon(
              Icons.event_available_outlined,
              size: 48,
              color: Color(0xFF667EEA),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No earnings scheduled',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1A1D29),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'None of your holdings have earnings in the next 3 weeks,\nor no portfolios have been uploaded yet.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF6B7280),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(50),
            ),
            child: const Icon(
              Icons.error_outline,
              size: 48,
              color: Color(0xFFEF4444),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Failed to load earnings',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1A1D29),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? 'Unknown error',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _load,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF667EEA),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: Text('Retry',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
