import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../providers/portfolio_provider.dart';
import '../models/portfolio.dart';
import 'portfolio_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final Function(int)? onNavigateTo;

  const DashboardScreen({super.key, this.onNavigateTo});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PortfolioProvider>(
        context,
        listen: false,
      ).loadAllPortfolios();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PortfolioProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return _buildLoadingState();
        }

        if (provider.portfolios.isEmpty) {
          return _buildEmptyState();
        }

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCards(provider),
              const SizedBox(height: 32),
              _buildPortfolioGrid(provider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(color: Color(0xFF667EEA)),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4FF),
              borderRadius: BorderRadius.circular(60),
            ),
            child: const Icon(
              Icons.pie_chart_outline,
              size: 60,
              color: Color(0xFF667EEA),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No Portfolios Found',
            style: GoogleFonts.inter(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Upload an Excel file to get started with portfolio tracking',
            style: GoogleFonts.inter(
              fontSize: 16,
              color: const Color(0xFF6B7280),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(PortfolioProvider provider) {
    final totalValue = provider.totalPortfolioValue;
    final totalGainLoss = provider.totalGainLoss;
    final gainLossPercent = totalValue > 0
        ? (totalGainLoss / (totalValue - totalGainLoss)) * 100
        : 0.0;
    final dailyChange = provider.totalDailyChange;
    final ytdChange = provider.totalYtdChange;
    final dailyPercent = _percentFromChange(dailyChange, totalValue);
    final ytdPercent = _percentFromChange(ytdChange, totalValue);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 768;

        return Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: isSmallScreen
                ? Column(
                    children: [
                      _buildSummarySection(
                        'Total Portfolio Value',
                        _formatCurrency(totalValue),
                        Icons.account_balance_wallet,
                        const Color(0xFF10B981),
                        const Color(0xFFECFDF5),
                      ),
                      const SizedBox(height: 24),
                      _buildSummarySection(
                        'Today',
                        _formatChangeText(dailyChange, dailyPercent),
                        (dailyChange ?? 0) >= 0
                            ? Icons.trending_up
                            : Icons.trending_down,
                        (dailyChange ?? 0) >= 0
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                        (dailyChange ?? 0) >= 0
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFFEF2F2),
                      ),
                      const SizedBox(height: 24),
                      _buildSummarySection(
                        'YTD',
                        _formatChangeText(ytdChange, ytdPercent),
                        (ytdChange ?? 0) >= 0
                            ? Icons.trending_up
                            : Icons.trending_down,
                        (ytdChange ?? 0) >= 0
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                        (ytdChange ?? 0) >= 0
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFFEF2F2),
                      ),
                      const SizedBox(height: 24),
                      _buildSummarySection(
                        'Total Gain/Loss',
                        '${_formatCurrency(totalGainLoss)} (${gainLossPercent.toStringAsFixed(2)}%)',
                        totalGainLoss >= 0
                            ? Icons.trending_up
                            : Icons.trending_down,
                        totalGainLoss >= 0
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                        totalGainLoss >= 0
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFFEF2F2),
                      ),
                      const SizedBox(height: 24),
                      _buildSummarySection(
                        'Active Portfolios',
                        provider.portfolios.length.toString(),
                        Icons.pie_chart,
                        const Color(0xFF667EEA),
                        const Color(0xFFF0F4FF),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      // Total Portfolio Value Section
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.account_balance_wallet,
                                    color: Color(0xFF10B981),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Total Portfolio Value',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: const Color(0xFF6B7280),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _formatCurrency(totalValue),
                              style: GoogleFonts.inter(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1F2937),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _buildChangeStat(
                                    'Today',
                                    dailyChange,
                                    dailyPercent,
                                    isLargeScreen: true,
                                    isMediumScreen: true,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildChangeStat(
                                    'YTD',
                                    ytdChange,
                                    ytdPercent,
                                    isLargeScreen: true,
                                    isMediumScreen: true,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Divider
                      Container(
                        width: 1,
                        height: 60,
                        color: const Color(0xFFE5E7EB),
                        margin: const EdgeInsets.symmetric(horizontal: 24),
                      ),

                      // Gain/Loss Section
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: totalGainLoss >= 0
                                        ? const Color(0xFFECFDF5)
                                        : const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    totalGainLoss >= 0
                                        ? Icons.trending_up
                                        : Icons.trending_down,
                                    color: totalGainLoss >= 0
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Total Gain/Loss',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: const Color(0xFF6B7280),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _formatCurrency(totalGainLoss),
                                  style: GoogleFonts.inter(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    color: totalGainLoss >= 0
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '(${gainLossPercent.toStringAsFixed(2)}%)',
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: totalGainLoss >= 0
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Divider
                      Container(
                        width: 1,
                        height: 60,
                        color: const Color(0xFFE5E7EB),
                        margin: const EdgeInsets.symmetric(horizontal: 24),
                      ),

                      // Active Portfolios Section
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0F4FF),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.pie_chart,
                                    color: Color(0xFF667EEA),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Active Portfolios',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: const Color(0xFF6B7280),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              provider.portfolios.length.toString(),
                              style: GoogleFonts.inter(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildSummarySection(
    String title,
    String value,
    IconData icon,
    Color iconColor,
    Color backgroundColor,
  ) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFF6B7280),
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1F2937),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPortfolioGrid(PortfolioProvider provider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;

        // Calculate number of columns based on screen width
        int crossAxisCount;
        double childAspectRatio;

        if (screenWidth > 1200) {
          crossAxisCount = 4;
          childAspectRatio = 0.95;
        } else if (screenWidth > 900) {
          crossAxisCount = 3;
          childAspectRatio = 0.9;
        } else if (screenWidth > 600) {
          crossAxisCount = 2;
          childAspectRatio = 0.85;
        } else {
          crossAxisCount = 1;
          childAspectRatio = 1.1;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: provider.portfolios.length,
          itemBuilder: (context, index) {
            return _buildPortfolioCard(
              provider.portfolios[index],
              screenWidth: screenWidth,
            );
          },
        );
      },
    );
  }

  Widget _buildPortfolioCard(
    Portfolio portfolio, {
    required double screenWidth,
  }) {
    final isLargeScreen = screenWidth > 1200;
    final isMediumScreen = screenWidth > 900;
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PortfolioDetailScreen(
                portfolio: portfolio,
                onNavigateTo: widget.onNavigateTo,
              ),
            ),
          );
        },
        child: Padding(
          padding: EdgeInsets.all(
            isLargeScreen ? 24 : (isMediumScreen ? 20 : 16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      portfolio.portfolioName,
                      style: GoogleFonts.inter(
                        fontSize: isLargeScreen
                            ? 18
                            : (isMediumScreen ? 16 : 14),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F2937),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: portfolio.totalGainLoss >= 0
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${portfolio.percentageChange.toStringAsFixed(2)}%',
                      style: GoogleFonts.inter(
                        fontSize: isLargeScreen
                            ? 12
                            : (isMediumScreen ? 11 : 10),
                        fontWeight: FontWeight.w600,
                        color: portfolio.totalGainLoss >= 0
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: isLargeScreen ? 16 : (isMediumScreen ? 14 : 12)),
              Text(
                'Total Value',
                style: GoogleFonts.inter(
                  fontSize: isLargeScreen ? 14 : (isMediumScreen ? 13 : 12),
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatCurrency(portfolio.totalValue),
                style: GoogleFonts.inter(
                  fontSize: isLargeScreen ? 24 : (isMediumScreen ? 20 : 18),
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1F2937),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: isLargeScreen ? 12 : (isMediumScreen ? 10 : 8)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildChangeStat(
                      'Today',
                      portfolio.dailyChange,
                      portfolio.dailyChangePercent,
                      isLargeScreen: isLargeScreen,
                      isMediumScreen: isMediumScreen,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildChangeStat(
                      'YTD',
                      portfolio.ytdChange,
                      portfolio.ytdChangePercent,
                      isLargeScreen: isLargeScreen,
                      isMediumScreen: isMediumScreen,
                    ),
                  ),
                ],
              ),
              SizedBox(height: isLargeScreen ? 12 : (isMediumScreen ? 10 : 8)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Gain/Loss',
                          style: GoogleFonts.inter(
                            fontSize: isLargeScreen
                                ? 12
                                : (isMediumScreen ? 11 : 10),
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatCurrency(portfolio.totalGainLoss),
                          style: GoogleFonts.inter(
                            fontSize: isLargeScreen
                                ? 16
                                : (isMediumScreen ? 14 : 12),
                            fontWeight: FontWeight.w600,
                            color: portfolio.totalGainLoss >= 0
                                ? const Color(0xFF10B981)
                                : const Color(0xFFEF4444),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Beta',
                          style: GoogleFonts.inter(
                            fontSize: isLargeScreen
                                ? 12
                                : (isMediumScreen ? 11 : 10),
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          portfolio.weightedBeta?.toStringAsFixed(2) ?? '1.00',
                          style: GoogleFonts.inter(
                            fontSize: isLargeScreen
                                ? 16
                                : (isMediumScreen ? 14 : 12),
                            fontWeight: FontWeight.w600,
                            color: _getBetaColor(portfolio.weightedBeta ?? 1.0),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Holdings',
                          style: GoogleFonts.inter(
                            fontSize: isLargeScreen
                                ? 12
                                : (isMediumScreen ? 11 : 10),
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${portfolio.holdings.length} stocks',
                          style: GoogleFonts.inter(
                            fontSize: isLargeScreen
                                ? 16
                                : (isMediumScreen ? 14 : 12),
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  double? _percentFromChange(double? change, double totalValue) {
    if (change == null) return null;
    final base = totalValue - change;
    if (base == 0) return null;
    return (change / base) * 100;
  }

  String _formatChangeText(double? change, double? percent) {
    if (change == null || percent == null) return '—';
    final sign = change >= 0 ? '+' : '';
    return '$sign${_formatCurrency(change)} ($sign${percent.toStringAsFixed(2)}%)';
  }

  Widget _buildChangeStat(
    String label,
    double? change,
    double? percent, {
    required bool isLargeScreen,
    required bool isMediumScreen,
  }) {
    final labelStyle = GoogleFonts.inter(
      fontSize: isLargeScreen ? 12 : (isMediumScreen ? 11 : 10),
      color: const Color(0xFF6B7280),
    );

    if (change == null || percent == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: labelStyle),
          const SizedBox(height: 2),
          Text(
            '—',
            style: GoogleFonts.inter(
              fontSize: isLargeScreen ? 14 : (isMediumScreen ? 13 : 11),
              fontWeight: FontWeight.w600,
              color: const Color(0xFF6B7280),
            ),
          ),
        ],
      );
    }

    final color = change >= 0
        ? const Color(0xFF10B981)
        : const Color(0xFFEF4444);
    final sign = change >= 0 ? '+' : '';
    final valueStyle = GoogleFonts.inter(
      fontSize: isLargeScreen ? 14 : (isMediumScreen ? 13 : 11),
      fontWeight: FontWeight.w600,
      color: color,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: labelStyle),
        const SizedBox(height: 2),
        Text(
          '$sign${_formatCurrency(change)}',
          style: valueStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          '($sign${percent.toStringAsFixed(2)}%)',
          style: valueStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Color _getBetaColor(double beta) {
    if (beta < 0.8) {
      return const Color(0xFF10B981); // Green for low beta (less volatile)
    } else if (beta > 1.2) {
      return const Color(0xFFEF4444); // Red for high beta (more volatile)
    } else {
      return const Color(0xFF667EEA); // Blue for beta around 1 (market level)
    }
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    return formatter.format(amount);
  }
}
