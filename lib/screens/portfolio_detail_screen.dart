import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/portfolio.dart';
import '../models/stock_holding.dart';
import '../services/api_service.dart';

class PortfolioDetailScreen extends StatefulWidget {
  final Portfolio portfolio;
  final Function(int)? onNavigateTo;

  const PortfolioDetailScreen({
    super.key,
    required this.portfolio,
    this.onNavigateTo,
  });

  @override
  State<PortfolioDetailScreen> createState() => _PortfolioDetailScreenState();
}

class _PortfolioDetailScreenState extends State<PortfolioDetailScreen> {
  String _selectedTimeframe = '1Y';
  final List<String> _timeframes = ['YTD', '1Y', '3Y', '5Y'];

  // Sorting state
  String _sortBy = 'symbol';
  String _sortOrder = 'asc';
  Portfolio? _sortedPortfolio;

  // Grouping state
  String _groupBy = 'None';
  final List<String> _groupOptions = ['None', 'Sector', 'Industry'];

  // Refresh state
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _sortedPortfolio = widget.portfolio;
  }

  Portfolio get currentPortfolio => _sortedPortfolio ?? widget.portfolio;

  Future<void> _refreshPrices() async {
    setState(() => _isRefreshing = true);
    try {
      final refreshed = await ApiService.refreshPortfolioPrices(
        widget.portfolio.portfolioName,
        sortBy: _sortBy,
        sortOrder: _sortOrder,
      );
      setState(() {
        _sortedPortfolio = refreshed;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prices refreshed successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to refresh: ${e.toString()}')),
      );
    } finally {
      setState(() => _isRefreshing = false);
    }
  }

  Future<void> _sortByColumn(String column) async {
    final newSortOrder = (_sortBy == column && _sortOrder == 'asc') ? 'desc' : 'asc';
    
    setState(() {
      _sortBy = column;
      _sortOrder = newSortOrder;
    });

    try {
      final sortedPortfolio = await ApiService.getPortfolioDetails(
        widget.portfolio.portfolioName,
        sortBy: _sortBy,
        sortOrder: _sortOrder,
      );
      
      setState(() {
        _sortedPortfolio = sortedPortfolio;
      });
    } catch (e) {
      // Handle error, maybe show a snackbar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to sort: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1D29)),
        ),
        title: Text(
          currentPortfolio.portfolioName,
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1A1D29),
          ),
        ),
        actions: [
          _isRefreshing
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  onPressed: _refreshPrices,
                  icon: const Icon(Icons.refresh, color: Color(0xFF1A1D29)),
                  tooltip: 'Refresh prices',
                ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildNavLinks(),
            const SizedBox(height: 16),
            _buildPortfolioSummary(),
            const SizedBox(height: 32),
            _buildPerformanceChart(),
            const SizedBox(height: 32),
            _buildAllocationChart(),
            const SizedBox(height: 32),
            _buildHoldingsTable(),
          ],
        ),
      ),
    );
  }

  Widget _buildNavLinks() {
    return Row(
      children: [
        _buildNavChip(
          icon: Icons.dashboard_outlined,
          label: 'Dashboard',
          onTap: () {
            Navigator.pop(context);
            // Already returns to Dashboard (index 0) since that's where we came from
          },
        ),
        const SizedBox(width: 10),
        _buildNavChip(
          icon: Icons.analytics_outlined,
          label: 'Analytics',
          onTap: () {
            Navigator.pop(context);
            widget.onNavigateTo?.call(2);
          },
        ),
      ],
    );
  }

  Widget _buildNavChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: const Color(0xFF667EEA)),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF667EEA),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortfolioSummary() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Portfolio Summary',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildSummaryItem(
                    'Total Value',
                    _formatCurrency(currentPortfolio.totalValue),
                    const Color(0xFF10B981),
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    'Total Gain/Loss',
                    _formatCurrency(currentPortfolio.totalGainLoss),
                    currentPortfolio.totalGainLoss >= 0
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    'Percentage Change',
                    '${currentPortfolio.percentageChange.toStringAsFixed(2)}%',
                    currentPortfolio.percentageChange >= 0
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    'Holdings Count',
                    currentPortfolio.holdings.length.toString(),
                    const Color(0xFF667EEA),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String title, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 14,
            color: const Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget _buildPerformanceChart() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Portfolio Performance',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                _buildTimeframeSelector(),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 300,
              child: currentPortfolio.historicalData.isNotEmpty
                  ? _buildLineChart()
                  : _buildNoDataMessage('No historical data available'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeframeSelector() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _timeframes.map((timeframe) {
          final isSelected = timeframe == _selectedTimeframe;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedTimeframe = timeframe;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                timeframe,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? const Color(0xFF667EEA)
                      : const Color(0xFF6B7280),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLineChart() {
    final filteredData = _getFilteredHistoricalData();

    if (filteredData.isEmpty) {
      return _buildNoDataMessage('No data available for selected timeframe');
    }

    final spots = filteredData
        .asMap()
        .entries
        .map((entry) => FlSpot(entry.key.toDouble(), entry.value.value))
        .toList();

    final minY = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b) * 0.95;
    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) * 1.05;
    final yInterval = _niceYInterval(maxY - minY);

    // Show ~6 evenly spaced X labels
    final xLabelEvery = filteredData.length > 12
        ? (filteredData.length / 6).round()
        : filteredData.length > 6
            ? 2
            : 1;

    final useLongDateFormat =
        _selectedTimeframe == '3Y' || _selectedTimeframe == '5Y';

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: const Color(0xFFE5E7EB), strokeWidth: 1);
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: xLabelEvery.toDouble(),
              getTitlesWidget: (double value, TitleMeta meta) {
                final idx = value.toInt();
                if (idx < filteredData.length && idx % xLabelEvery == 0) {
                  final date = filteredData[idx].date;
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      useLongDateFormat
                          ? DateFormat('MMM yy').format(date)
                          : DateFormat('MM/dd').format(date),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: yInterval,
              getTitlesWidget: (double value, TitleMeta meta) {
                return Text(
                  _formatAxisValue(value),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: const Color(0xFF6B7280),
                  ),
                );
              },
              reservedSize: 64,
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: (filteredData.length - 1).toDouble(),
        minY: minY,
        maxY: maxY,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            gradient: const LinearGradient(
              colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
            ),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF667EEA).withOpacity(0.3),
                  const Color(0xFF667EEA).withOpacity(0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _niceYInterval(double range) {
    if (range <= 0) return 1000;
    final raw = range / 5;
    for (final step in [
      100000.0, 50000.0, 20000.0, 10000.0,
      5000.0, 2000.0, 1000.0, 500.0, 200.0, 100.0, 50.0
    ]) {
      if (raw >= step) return step;
    }
    return 10.0;
  }

  String _formatAxisValue(double value) {
    if (value >= 1000000) return '\$${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return '\$${(value / 1000).toStringAsFixed(0)}K';
    return '\$${value.toStringAsFixed(0)}';
  }

  Widget _buildAllocationChart() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Holdings Performance',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                _buildChartLegend(),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(height: 400, child: _buildBarChart()),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart() {
    // Sort holdings by total value in descending order
    final sortedHoldings = List.from(currentPortfolio.holdings)
      ..sort((a, b) => b.totalValue.compareTo(a.totalValue));

    // Calculate the maximum value for scaling
    double maxPurchaseCost = 0;
    double maxCurrentValue = 0;
    
    for (final holding in sortedHoldings) {
      final purchaseCost = holding.avgCost * holding.quantity;
      maxPurchaseCost = maxPurchaseCost > purchaseCost ? maxPurchaseCost : purchaseCost;
      maxCurrentValue = maxCurrentValue > holding.totalValue ? maxCurrentValue : holding.totalValue;
    }
    
    final maxValue = maxPurchaseCost > maxCurrentValue ? maxPurchaseCost : maxCurrentValue;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxValue * 1.1,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (group) => const Color(0xFF1F2937),
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final holding = sortedHoldings[group.x];
              final purchaseCost = holding.avgCost * holding.quantity;
              final isCurrentValue = rodIndex == 1;
              
              return BarTooltipItem(
                '${holding.symbol}\n${isCurrentValue ? 'Current Value' : 'Purchase Cost'}: ${_formatCurrency(isCurrentValue ? holding.totalValue : purchaseCost)}',
                GoogleFonts.inter(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (double value, TitleMeta meta) {
                if (value.toInt() < sortedHoldings.length) {
                  final holding = sortedHoldings[value.toInt()];
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      holding.symbol,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF6B7280),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
              reservedSize: 30,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (double value, TitleMeta meta) {
                return Text(
                  '\$${(value / 1000).toStringAsFixed(0)}K',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF6B7280),
                  ),
                );
              },
              reservedSize: 60,
              interval: maxValue / 5,
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: sortedHoldings.asMap().entries.map((entry) {
          final index = entry.key;
          final holding = entry.value;
          final purchaseCost = holding.avgCost * holding.quantity;
          final currentValue = holding.totalValue;
          final isGain = currentValue > purchaseCost;
          
          return BarChartGroupData(
            x: index,
            barRods: [
              // Purchase cost bar (blue)
              BarChartRodData(
                toY: purchaseCost,
                color: const Color(0xFF3B82F6), // Blue
                width: 16,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              // Current value bar (green if gain, red if loss)
              BarChartRodData(
                toY: currentValue,
                color: isGain 
                    ? const Color(0xFF10B981) // Green
                    : const Color(0xFFEF4444), // Red
                width: 16,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
            ],
            barsSpace: 4, // Space between the two bars in each group
          );
        }).toList(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxValue / 5,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: const Color(0xFFE5E7EB), strokeWidth: 1);
          },
        ),
      ),
    );
  }

  Widget _buildChartLegend() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildLegendItem('Purchase Cost', const Color(0xFF3B82F6)),
        const SizedBox(width: 16),
        _buildLegendItem('Current Value (Gain)', const Color(0xFF10B981)),
        const SizedBox(width: 16),
        _buildLegendItem('Current Value (Loss)', const Color(0xFFEF4444)),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: const Color(0xFF6B7280),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildHoldingsTable() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Holdings Details',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                _buildGroupingSelector(),
              ],
            ),
            const SizedBox(height: 20),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 1000, // Fixed width to ensure all columns fit
                child: _groupBy == 'None'
                    ? Column(
                        children: [
                          _buildHoldingsTableHeader(),
                          const Divider(color: Color(0xFFE5E7EB)),
                          ...currentPortfolio.holdings.map(
                            (holding) => _buildHoldingRow(holding),
                          ),
                        ],
                      )
                    : _buildGroupedHoldings(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHoldingsTableHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(flex: 2, child: _buildSortableHeaderCell('Stock', 'symbol')),
          Expanded(flex: 1, child: _buildSortableHeaderCell('Quantity', 'quantity')),
          Expanded(flex: 1, child: _buildSortableHeaderCell('Avg. Cost', 'avgCost')),
          Expanded(flex: 1, child: _buildSortableHeaderCell('Current Price', 'currentPrice')),
          Expanded(flex: 1, child: _buildSortableHeaderCell('Total Value', 'totalValue')),
          Expanded(flex: 1, child: _buildSortableHeaderCell('Hold Time', 'holdTime')),
          Expanded(flex: 1, child: _buildSortableHeaderCell('CAGR / G/L%', 'cagr')),
          Expanded(flex: 1, child: _buildSortableHeaderCell('Gain/Loss', 'gainLossPercent')),
        ],
      ),
    );
  }

  Widget _buildSortableHeaderCell(String text, String sortKey) {
    final isCurrentSort = _sortBy == sortKey;
    final isAscending = _sortOrder == 'asc';
    
    return GestureDetector(
      onTap: () => _sortByColumn(sortKey),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isCurrentSort ? const Color(0xFF667EEA) : const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(width: 4),
          if (isCurrentSort)
            Icon(
              isAscending ? Icons.arrow_upward : Icons.arrow_downward,
              size: 14,
              color: const Color(0xFF667EEA),
            )
          else
            const Icon(
              Icons.unfold_more,
              size: 14,
              color: Color(0xFF9CA3AF),
            ),
        ],
      ),
    );
  }

  Widget _buildHoldingRow(StockHolding holding) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  holding.symbol,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                Text(
                  holding.stockName,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              holding.quantity.toString(),
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF1F2937),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              _formatCurrency(holding.avgCost),
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF1F2937),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              _formatCurrency(holding.currentPrice),
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF1F2937),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              _formatCurrency(holding.totalValue),
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF1F2937),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              holding.holdTime ?? 'Unknown',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF1F2937),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: _buildCagrOrGainLoss(holding),
          ),
          Expanded(
            flex: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatCurrency(holding.gainLoss),
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: holding.gainLoss >= 0
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                  ),
                ),
                Text(
                  '${holding.gainLossPercent.toStringAsFixed(2)}%',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: holding.gainLoss >= 0
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataMessage(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.show_chart, size: 64, color: Color(0xFFD1D5DB)),
          const SizedBox(height: 16),
          Text(
            message,
            style: GoogleFonts.inter(
              fontSize: 16,
              color: const Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }


  List<dynamic> _getFilteredHistoricalData() {
    final now = DateTime.now();
    DateTime cutoffDate;

    switch (_selectedTimeframe) {
      case 'YTD':
        cutoffDate = DateTime(now.year, 1, 1);
        break;
      case '1Y':
        cutoffDate = now.subtract(const Duration(days: 365));
        break;
      case '3Y':
        cutoffDate = now.subtract(const Duration(days: 365 * 3));
        break;
      case '5Y':
        cutoffDate = now.subtract(const Duration(days: 365 * 5));
        break;
      default:
        cutoffDate = now.subtract(const Duration(days: 365));
    }

    return currentPortfolio.historicalData
        .where((data) => data.date.isAfter(cutoffDate))
        .toList();
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    return formatter.format(amount);
  }

  Color _getCAGRColor(double? cagr) {
    if (cagr == null) return const Color(0xFF6B7280);
    if (cagr >= 15.0) return const Color(0xFF10B981);
    if (cagr >= 8.0) return const Color(0xFF059669);
    if (cagr >= 0.0) return const Color(0xFF667EEA);
    if (cagr >= -10.0) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  Widget _buildCagrOrGainLoss(StockHolding holding) {
    final isUnderOneYear = holding.purchaseDate != null &&
        DateTime.now().difference(holding.purchaseDate!).inDays < 365;

    if (isUnderOneYear) {
      final gl = holding.gainLossPercent;
      final color =
          gl >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${gl >= 0 ? '+' : ''}${gl.toStringAsFixed(1)}%',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          Text(
            'G/L%',
            style: GoogleFonts.inter(
              fontSize: 10,
              color: const Color(0xFF9CA3AF),
            ),
          ),
        ],
      );
    }

    return Text(
      holding.cagr != null ? '${holding.cagr!.toStringAsFixed(1)}%' : 'N/A',
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: _getCAGRColor(holding.cagr),
      ),
    );
  }

  Widget _buildGroupingSelector() {
    return Row(
      children: [
        Text(
          'Group by: ',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: const Color(0xFF6B7280),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: _groupOptions.map((option) {
              final isSelected = option == _groupBy;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _groupBy = option;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 2,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    option,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected
                          ? const Color(0xFF667EEA)
                          : const Color(0xFF6B7280),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Map<String, List<StockHolding>> _groupHoldings() {
    final Map<String, List<StockHolding>> grouped = {};

    for (var holding in currentPortfolio.holdings) {
      String groupKey;

      if (_groupBy == 'Sector') {
        groupKey = holding.sector ?? 'Unknown Sector';
      } else if (_groupBy == 'Industry') {
        groupKey = holding.industry ?? 'Unknown Industry';
      } else {
        groupKey = 'All Holdings';
      }

      if (!grouped.containsKey(groupKey)) {
        grouped[groupKey] = [];
      }
      grouped[groupKey]!.add(holding);
    }

    return grouped;
  }

  Widget _buildGroupedHoldings() {
    final groupedHoldings = _groupHoldings();
    final sortedGroups = groupedHoldings.keys.toList()..sort();

    return Column(
      children: sortedGroups.map((groupName) {
        final holdings = groupedHoldings[groupName]!;
        final groupTotalValue = holdings.fold<double>(
          0, (sum, holding) => sum + holding.totalValue
        );
        final groupTotalGainLoss = holdings.fold<double>(
          0, (sum, holding) => sum + holding.gainLoss
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Group header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        groupName,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF667EEA).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${holdings.length} ${holdings.length == 1 ? 'stock' : 'stocks'}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF667EEA),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        'Total: ${_formatCurrency(groupTotalValue)}',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'Gain/Loss: ${_formatCurrency(groupTotalGainLoss)}',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: groupTotalGainLoss >= 0
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Group table header
            _buildHoldingsTableHeader(),
            const Divider(color: Color(0xFFE5E7EB)),
            // Group holdings rows
            ...holdings.map((holding) => _buildHoldingRow(holding)),
            const SizedBox(height: 16),
          ],
        );
      }).toList(),
    );
  }
}
