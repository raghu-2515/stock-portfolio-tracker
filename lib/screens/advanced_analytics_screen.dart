import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/stock_analysis.dart';
import '../services/api_service.dart';

enum AnalyticsMode { analyze, compare }

class AdvancedAnalyticsScreen extends StatefulWidget {
  const AdvancedAnalyticsScreen({super.key});

  @override
  State<AdvancedAnalyticsScreen> createState() =>
      _AdvancedAnalyticsScreenState();
}

class _AdvancedAnalyticsScreenState extends State<AdvancedAnalyticsScreen> {
  // Common state
  List<PortfolioStock> _portfolioStocks = [];
  PortfolioStock? _selectedStock;
  Map<String, List<PortfolioStock>> _portfolioStockMap = {};
  String? _selectedPortfolioName;
  bool _isLoading = false;
  String? _errorMessage;
  int _selectedDays = 365;
  AnalyticsMode _mode = AnalyticsMode.analyze;

  // Analyze mode state
  StockAnalysis? _analysis;
  double? _avgPurchaseCost;

  // Compare mode state
  final TextEditingController _compareSymbolController = TextEditingController();
  StockAnalysis? _stock1Analysis;
  StockAnalysis? _stock2Analysis;
  double? _sharedRiskFreeRate;
  double? _sharedMarketReturn;

  final List<int> _dayOptions = [30, 90, 180, 365, 730, 1825];
  final Map<int, String> _dayLabels = {
    30: '1M',
    90: '3M',
    180: '6M',
    365: '1Y',
    730: '2Y',
    1825: '5Y',
  };

  @override
  void initState() {
    super.initState();
    _loadPortfolioStocks();
  }

  @override
  void dispose() {
    _compareSymbolController.dispose();
    super.dispose();
  }

  Future<void> _loadPortfolioStocks() async {
    try {
      final portfolios = await ApiService.getAllPortfolios();
      final Map<String, List<PortfolioStock>> map = {};
      for (final portfolio in portfolios) {
        map[portfolio.portfolioName] = portfolio.holdings
            .map((h) => PortfolioStock(symbol: h.symbol, name: h.stockName))
            .toList();
      }
      setState(() {
        _portfolioStockMap = map;
        final names = map.keys.toList();
        if (names.isNotEmpty) {
          _selectedPortfolioName = names.first;
          _portfolioStocks = map[_selectedPortfolioName!] ?? [];
          if (_portfolioStocks.isNotEmpty) {
            _selectedStock = _portfolioStocks.first;
          }
        }
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load portfolio stocks: $e';
      });
    }
  }

  void _onPortfolioChanged(String? portfolioName) {
    if (portfolioName == null) return;
    final stocks = _portfolioStockMap[portfolioName] ?? [];
    setState(() {
      _selectedPortfolioName = portfolioName;
      _portfolioStocks = stocks;
      _selectedStock = stocks.isNotEmpty ? stocks.first : null;
      _analysis = null;
      _stock1Analysis = null;
      _stock2Analysis = null;
    });
  }

  Future<void> _loadStockAnalysis() async {
    if (_selectedStock == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final analysis = await ApiService.getStockAnalysis(
        _selectedStock!.symbol,
        days: _selectedDays,
      );

      double? avgCost;
      try {
        final portfolios = await ApiService.getAllPortfolios();
        for (final portfolio in portfolios) {
          final holding = portfolio.holdings.firstWhere(
            (h) => h.symbol == _selectedStock!.symbol,
            orElse: () => portfolio.holdings.first,
          );
          if (holding.symbol == _selectedStock!.symbol) {
            avgCost = holding.avgCost;
            break;
          }
        }
      } catch (e) {
        // Continue without avg cost
      }

      setState(() {
        _analysis = analysis;
        _avgPurchaseCost = avgCost;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load stock analysis: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadComparison() async {
    if (_selectedStock == null) return;
    final symbol2 = _compareSymbolController.text.trim().toUpperCase();
    if (symbol2.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a symbol to compare with';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await ApiService.compareStocks(
        _selectedStock!.symbol,
        symbol2,
        days: _selectedDays,
      );

      setState(() {
        _stock1Analysis = result['stock1'] as StockAnalysis;
        _stock2Analysis = result['stock2'] as StockAnalysis;
        _sharedRiskFreeRate = result['riskFreeRate'] as double?;
        _sharedMarketReturn = result['marketReturn'] as double?;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to compare stocks: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          _buildModeToggle(),
          const SizedBox(height: 24),
          _buildStockSelector(),
          const SizedBox(height: 24),
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_errorMessage != null)
            _buildErrorMessage()
          else if (_mode == AnalyticsMode.analyze && _analysis != null)
            _buildAnalysisContent()
          else if (_mode == AnalyticsMode.compare &&
              _stock1Analysis != null &&
              _stock2Analysis != null)
            _buildComparisonContent(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _mode == AnalyticsMode.analyze
              ? 'Individual Stock Performance Analysis'
              : 'Stock Comparison Analysis',
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _mode == AnalyticsMode.analyze
              ? 'Analyze individual stock performance with detailed metrics, CAPM valuation, and charts'
              : 'Compare two stocks side-by-side with CAPM-based expected returns',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: const Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }

  Widget _buildModeToggle() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildModeButton(
            label: 'Analyze Stock',
            icon: Icons.analytics_outlined,
            mode: AnalyticsMode.analyze,
          ),
          _buildModeButton(
            label: 'Compare Stocks',
            icon: Icons.compare_arrows,
            mode: AnalyticsMode.compare,
          ),
        ],
      ),
    );
  }

  Widget _buildModeButton({
    required String label,
    required IconData icon,
    required AnalyticsMode mode,
  }) {
    final isSelected = _mode == mode;
    return GestureDetector(
      onTap: () {
        setState(() {
          _mode = mode;
          _errorMessage = null;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? const Color(0xFF667EEA)
                  : const Color(0xFF6B7280),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? const Color(0xFF667EEA)
                    : const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockSelector() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_portfolioStockMap.isNotEmpty) ...[
            Text(
              'Filter by Portfolio',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 300,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedPortfolioName,
                        isExpanded: true,
                        items: _portfolioStockMap.keys.map((name) {
                          return DropdownMenuItem(
                            value: name,
                            child: Row(
                              children: [
                                const Icon(Icons.folder_outlined,
                                    size: 16, color: Color(0xFF667EEA)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    name,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: _onPortfolioChanged,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${_portfolioStocks.length} stock${_portfolioStocks.length == 1 ? '' : 's'}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _mode == AnalyticsMode.compare
                          ? 'Stock 1 (Portfolio)'
                          : 'Select Stock',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<PortfolioStock>(
                          value: _selectedStock,
                          isExpanded: true,
                          items: _portfolioStocks.map((stock) {
                            return DropdownMenuItem(
                              value: stock,
                              child: Text(
                                '${stock.symbol} - ${stock.name}',
                                style: GoogleFonts.inter(fontSize: 14),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedStock = value;
                              _analysis = null;
                              _stock1Analysis = null;
                              _stock2Analysis = null;
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_mode == AnalyticsMode.compare) ...[
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Stock 2 (Enter Symbol)',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _compareSymbolController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'e.g. MSFT',
                          hintStyle: GoogleFonts.inter(
                            fontSize: 14,
                            color: const Color(0xFF9CA3AF),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                        ),
                        style: GoogleFonts.inter(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Time Period',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: _dayOptions.map((days) {
                        final isSelected = _selectedDays == days;
                        return ChoiceChip(
                          label: Text(_dayLabels[days]!),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedDays = days;
                                _analysis = null;
                                _stock1Analysis = null;
                                _stock2Analysis = null;
                              });
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: ElevatedButton.icon(
                  onPressed: _selectedStock != null
                      ? (_mode == AnalyticsMode.analyze
                          ? _loadStockAnalysis
                          : _loadComparison)
                      : null,
                  icon: Icon(_mode == AnalyticsMode.analyze
                      ? Icons.analytics
                      : Icons.compare_arrows),
                  label: Text(_mode == AnalyticsMode.analyze
                      ? 'Analyze'
                      : 'Compare'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage!,
              style: GoogleFonts.inter(
                color: Colors.red.shade700,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────
  // ANALYZE MODE CONTENT
  // ──────────────────────────────

  Widget _buildAnalysisContent() {
    if (_analysis == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCompanyHeader(_analysis!),
        const SizedBox(height: 24),
        _buildCurrentQuote(_analysis!),
        const SizedBox(height: 24),
        _buildPerformanceMetrics(_analysis!),
        const SizedBox(height: 24),
        if (_analysis!.capmData != null) ...[
          _buildCAPMSection(_analysis!.capmData!),
          const SizedBox(height: 24),
        ],
        _buildPriceChart(_analysis!, avgPurchaseCost: _avgPurchaseCost),
        const SizedBox(height: 24),
        _buildPriceBoxPlot(_analysis!),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildFinancials(_analysis!)),
            const SizedBox(width: 16),
            Expanded(
                child: _buildPriceTargetAndRecommendations(_analysis!)),
          ],
        ),
      ],
    );
  }

  // ──────────────────────────────
  // COMPARE MODE CONTENT
  // ──────────────────────────────

  Widget _buildComparisonContent() {
    final s1 = _stock1Analysis!;
    final s2 = _stock2Analysis!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildComparisonSummary(s1, s2),
        const SizedBox(height: 24),
        _buildComparisonTable(s1, s2),
        const SizedBox(height: 24),
        _buildComparisonWinner(s1, s2),
        const SizedBox(height: 24),
        // Side-by-side price charts
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildPriceChart(s1, title: '${s1.symbol} Price History'),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildPriceChart(s2, title: '${s2.symbol} Price History'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        // Side-by-side bar charts
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildPriceBoxPlot(s1, title: '${s1.symbol} Price Distribution by Period')),
            const SizedBox(width: 16),
            Expanded(child: _buildPriceBoxPlot(s2, title: '${s2.symbol} Price Distribution by Period')),
          ],
        ),
        const SizedBox(height: 24),
        // Side-by-side financials
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildFinancials(s1, title: '${s1.symbol} Financials')),
            const SizedBox(width: 16),
            Expanded(child: _buildFinancials(s2, title: '${s2.symbol} Financials')),
          ],
        ),
      ],
    );
  }

  Widget _buildComparisonSummary(StockAnalysis s1, StockAnalysis s2) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Comparison: ${s1.companyProfile.longName ?? s1.symbol} vs ${s2.companyProfile.longName ?? s2.symbol}',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 8),
          if (_sharedRiskFreeRate != null && _sharedMarketReturn != null)
            Text(
              'CAPM Parameters: Risk-Free Rate ${_sharedRiskFreeRate!.toStringAsFixed(2)}% | Market Return ${_sharedMarketReturn!.toStringAsFixed(2)}%',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF6B7280),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildComparisonTable(StockAnalysis s1, StockAnalysis s2) {
    final rows = <_CompareRow>[
      _CompareRow('Company', s1.companyProfile.longName ?? s1.symbol,
          s2.companyProfile.longName ?? s2.symbol),
      _CompareRow('Symbol', s1.symbol, s2.symbol),
      _CompareRow(
        'Current Price',
        '\$${s1.quote.currentPrice.toStringAsFixed(2)}',
        '\$${s2.quote.currentPrice.toStringAsFixed(2)}',
      ),
      _CompareRow(
        'Target Price',
        s1.capmData?.targetPrice != null
            ? '\$${s1.capmData!.targetPrice!.toStringAsFixed(2)}'
            : 'N/A',
        s2.capmData?.targetPrice != null
            ? '\$${s2.capmData!.targetPrice!.toStringAsFixed(2)}'
            : 'N/A',
      ),
      _CompareRow(
        'Beta',
        s1.capmData?.beta?.toStringAsFixed(4) ?? s1.financials?.beta?.toStringAsFixed(2) ?? 'N/A',
        s2.capmData?.beta?.toStringAsFixed(4) ?? s2.financials?.beta?.toStringAsFixed(2) ?? 'N/A',
      ),
      _CompareRow(
        'Dividend Yield',
        s1.capmData?.dividendYield != null
            ? '${s1.capmData!.dividendYield!.toStringAsFixed(2)}%'
            : 'N/A',
        s2.capmData?.dividendYield != null
            ? '${s2.capmData!.dividendYield!.toStringAsFixed(2)}%'
            : 'N/A',
      ),
      _CompareRow(
        'CAPM Return',
        s1.capmData?.capmReturn != null
            ? '${s1.capmData!.capmReturn!.toStringAsFixed(2)}%'
            : 'N/A',
        s2.capmData?.capmReturn != null
            ? '${s2.capmData!.capmReturn!.toStringAsFixed(2)}%'
            : 'N/A',
      ),
      _CompareRow(
        'Expected Return (CAPM + Div)',
        s1.capmData?.expectedReturn != null
            ? '${s1.capmData!.expectedReturn!.toStringAsFixed(2)}%'
            : 'N/A',
        s2.capmData?.expectedReturn != null
            ? '${s2.capmData!.expectedReturn!.toStringAsFixed(2)}%'
            : 'N/A',
      ),
      _CompareRow(
        'Potential Upside',
        s1.capmData?.potentialUpside != null
            ? '${s1.capmData!.potentialUpside!.toStringAsFixed(2)}%'
            : 'N/A',
        s2.capmData?.potentialUpside != null
            ? '${s2.capmData!.potentialUpside!.toStringAsFixed(2)}%'
            : 'N/A',
      ),
      _CompareRow(
        'P/E Ratio',
        s1.financials?.peRatio?.toStringAsFixed(2) ?? 'N/A',
        s2.financials?.peRatio?.toStringAsFixed(2) ?? 'N/A',
      ),
      _CompareRow(
        'Price to Book',
        s1.financials?.priceToBook?.toStringAsFixed(2) ?? 'N/A',
        s2.financials?.priceToBook?.toStringAsFixed(2) ?? 'N/A',
      ),
      _CompareRow(
        'Debt/Equity',
        s1.capmData?.debtToEquity?.toStringAsFixed(2) ?? 'N/A',
        s2.capmData?.debtToEquity?.toStringAsFixed(2) ?? 'N/A',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFFF9FAFB),
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text('Metric',
                      style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF6B7280))),
                ),
                Expanded(
                  flex: 2,
                  child: Text(s1.symbol,
                      textAlign: TextAlign.right,
                      style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF667EEA))),
                ),
                Expanded(
                  flex: 2,
                  child: Text(s2.symbol,
                      textAlign: TextAlign.right,
                      style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF10B981))),
                ),
              ],
            ),
          ),
          ...rows.asMap().entries.map((entry) {
            final i = entry.key;
            final row = entry.value;
            return Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: i.isEven ? Colors.white : const Color(0xFFF9FAFB),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(row.label,
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF374151))),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(row.value1,
                        textAlign: TextAlign.right,
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1F2937))),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(row.value2,
                        textAlign: TextAlign.right,
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1F2937))),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildComparisonWinner(StockAnalysis s1, StockAnalysis s2) {
    final er1 = s1.capmData?.expectedReturn;
    final er2 = s2.capmData?.expectedReturn;

    if (er1 == null && er2 == null) return const SizedBox.shrink();

    String message;
    Color bgColor;
    IconData icon;

    if (er1 != null && er2 != null) {
      if (er1 > er2) {
        message =
            '${s1.symbol} has a higher expected return (${er1.toStringAsFixed(2)}% vs ${er2.toStringAsFixed(2)}%)';
        bgColor = const Color(0xFFECFDF5);
        icon = Icons.trending_up;
      } else if (er2 > er1) {
        message =
            '${s2.symbol} has a higher expected return (${er2.toStringAsFixed(2)}% vs ${er1.toStringAsFixed(2)}%)';
        bgColor = const Color(0xFFECFDF5);
        icon = Icons.trending_up;
      } else {
        message = 'Both stocks have the same expected return (${er1.toStringAsFixed(2)}%)';
        bgColor = const Color(0xFFF0F4FF);
        icon = Icons.balance;
      }
    } else {
      message = 'Expected return data not available for both stocks';
      bgColor = const Color(0xFFFEF3C7);
      icon = Icons.info_outline;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF059669), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF065F46),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────
  // SHARED WIDGETS
  // ──────────────────────────────

  Widget _buildCompanyHeader(StockAnalysis analysis) {
    final profile = analysis.companyProfile;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.business,
                  color: Color(0xFF667EEA),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.longName ?? profile.symbol,
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    Text(
                      profile.symbol,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              if (profile.industry != null)
                _buildInfoChip('Industry', profile.industry!),
              if (profile.sector != null)
                _buildInfoChip('Sector', profile.sector!),
              if (profile.country != null)
                _buildInfoChip('Country', profile.country!),
              if (profile.marketCap != null)
                _buildInfoChip(
                  'Market Cap',
                  _formatMarketCap(profile.marketCap!),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$label: $value',
        style: GoogleFonts.inter(
          fontSize: 12,
          color: const Color(0xFF374151),
        ),
      ),
    );
  }

  Widget _buildCurrentQuote(StockAnalysis analysis) {
    final quote = analysis.quote;
    final changeColor =
        quote.change >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Current Quote',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildQuoteMetric(
                  'Current Price',
                  '\$${quote.currentPrice.toStringAsFixed(2)}',
                  color: changeColor,
                  subtitle:
                      '${quote.change >= 0 ? '+' : ''}${quote.change.toStringAsFixed(2)} (${quote.changePercent.toStringAsFixed(2)}%)',
                ),
              ),
              Expanded(
                child: _buildQuoteMetric(
                  'Open',
                  '\$${quote.open.toStringAsFixed(2)}',
                ),
              ),
              Expanded(
                child: _buildQuoteMetric(
                  'High',
                  '\$${quote.high.toStringAsFixed(2)}',
                ),
              ),
              Expanded(
                child: _buildQuoteMetric(
                  'Low',
                  '\$${quote.low.toStringAsFixed(2)}',
                ),
              ),
              Expanded(
                child: _buildQuoteMetric(
                  'Previous Close',
                  '\$${quote.previousClose.toStringAsFixed(2)}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuoteMetric(
    String label,
    String value, {
    Color? color,
    String? subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: const Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: color ?? const Color(0xFF1F2937),
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: color ?? const Color(0xFF6B7280),
            ),
          ),
      ],
    );
  }

  Widget _buildPerformanceMetrics(StockAnalysis analysis) {
    if (analysis.candles.isEmpty) {
      return const SizedBox.shrink();
    }

    final candles = analysis.candles;
    final closes = candles.map((c) => c.close).toList();
    final volumes = candles.map((c) => c.volume).toList();

    final firstClose = closes.first;
    final lastClose = closes.last;
    final totalReturn = ((lastClose - firstClose) / firstClose * 100);
    final avgClose = closes.reduce((a, b) => a + b) / closes.length;
    final highestClose = closes.reduce((a, b) => a > b ? a : b);
    final lowestClose = closes.reduce((a, b) => a < b ? a : b);

    final mean = avgClose;
    final variance = closes
            .map((c) => (c - mean) * (c - mean))
            .reduce((a, b) => a + b) /
        closes.length;
    final volatility = sqrt(variance);

    final avgVolume = volumes.reduce((a, b) => a + b) / volumes.length;

    // Build metric cards list, including CAPM if available
    final metricCards = <Widget>[
      _buildMetricCard(
        'Total Return',
        '${totalReturn.toStringAsFixed(2)}%',
        totalReturn >= 0 ? Colors.green : Colors.red,
      ),
      _buildMetricCard(
        'Avg Daily Close',
        '\$${avgClose.toStringAsFixed(2)}',
      ),
      _buildMetricCard(
        'Highest Close',
        '\$${highestClose.toStringAsFixed(2)}',
      ),
      _buildMetricCard(
        'Lowest Close',
        '\$${lowestClose.toStringAsFixed(2)}',
      ),
      _buildMetricCard(
        'Price Volatility',
        '\$${volatility.toStringAsFixed(2)}',
      ),
      _buildMetricCard(
        'Avg Volume',
        _formatVolume(avgVolume),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Performance Metrics',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 24,
            runSpacing: 16,
            children: metricCards,
          ),
        ],
      ),
    );
  }

  Widget _buildCAPMSection(CAPMData capm) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E7FF)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calculate, color: Color(0xFF667EEA), size: 20),
              const SizedBox(width: 8),
              Text(
                'CAPM Valuation',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1F2937),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Expected Return = Rf + \u03B2 \u00D7 (Rm - Rf) + Dividend Yield',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: const Color(0xFF6B7280),
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 16),
          // Row 1: CAPM inputs & computed return
          Wrap(
            spacing: 32,
            runSpacing: 12,
            children: [
              _buildCAPMMetric(
                  'Risk-Free Rate (Rf)', capm.riskFreeRate, suffix: '%'),
              _buildCAPMMetric(
                  'Market Return (Rm)', capm.marketReturn, suffix: '%'),
              _buildCAPMMetric('Beta (\u03B2)', capm.beta),
              _buildCAPMMetric(
                  'Dividend Yield', capm.dividendYield, suffix: '%'),
              _buildCAPMMetric('CAPM Return', capm.capmReturn, suffix: '%'),
              _buildCAPMMetric(
                'Expected Return',
                capm.expectedReturn,
                suffix: '%',
                highlight: true,
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Color(0xFFE5E7EB), height: 1),
          ),
          // Row 2: Price valuation — Current Price first, then Target Price
          Wrap(
            spacing: 32,
            runSpacing: 12,
            children: [
              _buildCAPMMetric(
                  'Current Price', capm.currentPrice, prefix: '\$'),
              _buildCAPMMetric(
                  'Target Price', capm.targetPrice, prefix: '\$'),
              _buildCAPMMetric(
                'Potential Upside',
                capm.potentialUpside,
                suffix: '%',
                highlight: true,
              ),
              _buildCAPMMetric('Debt/Equity', capm.debtToEquity),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCAPMMetric(
    String label,
    double? value, {
    String prefix = '',
    String suffix = '',
    bool highlight = false,
  }) {
    final displayValue =
        value != null ? '$prefix${value.toStringAsFixed(2)}$suffix' : 'N/A';
    Color textColor = const Color(0xFF1F2937);
    if (highlight && value != null) {
      textColor = value >= 0 ? const Color(0xFF059669) : const Color(0xFFDC2626);
    }

    return SizedBox(
      width: 160,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            displayValue,
            style: GoogleFonts.inter(
              fontSize: highlight ? 20 : 16,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceChart(
    StockAnalysis analysis, {
    double? avgPurchaseCost,
    String? title,
  }) {
    if (analysis.candles.isEmpty) {
      return const Center(child: Text('No historical data available'));
    }

    final candles = analysis.candles;
    final closes = candles.map((c) => c.close).toList();
    final maPeriod = _selectedDays >= 365 ? 200 : 50;
    final maLabel = _selectedDays >= 365 ? '200-Day MA' : '50-Day MA';
    final ma = _calculateMovingAverage(candles, maPeriod);

    final mean = closes.reduce((a, b) => a + b) / closes.length;
    final variance = closes
            .map((c) => (c - mean) * (c - mean))
            .reduce((a, b) => a + b) /
        closes.length;
    final stdDev = sqrt(variance);

    // Y scale must always contain ±2σ lines AND all price data
    final dataMin = closes.reduce((a, b) => a < b ? a : b);
    final dataMax = closes.reduce((a, b) => a > b ? a : b);
    final chartMinY = (mean - 2 * stdDev < dataMin ? mean - 2 * stdDev : dataMin) * 0.98;
    final chartMaxY = (mean + 2 * stdDev > dataMax ? mean + 2 * stdDev : dataMax) * 1.02;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title ?? '${analysis.symbol} Price History',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 300,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: const Color(0xFFE5E7EB),
                      strokeWidth: 1,
                    );
                  },
                ),
                extraLinesData: ExtraLinesData(
                  horizontalLines: [
                    if (avgPurchaseCost != null)
                      HorizontalLine(
                        y: avgPurchaseCost,
                        color: const Color(0xFFFB923C),
                        strokeWidth: 2,
                        dashArray: [8, 4],
                        label: HorizontalLineLabel(
                          show: true,
                          alignment: Alignment.topRight,
                          padding:
                              const EdgeInsets.only(right: 5, bottom: 5),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: const Color(0xFFFB923C),
                            fontWeight: FontWeight.w600,
                          ),
                          labelResolver: (line) =>
                              'Avg Cost: \$${avgPurchaseCost.toStringAsFixed(2)}',
                        ),
                      ),
                    HorizontalLine(
                      y: mean + stdDev,
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.6),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                      label: HorizontalLineLabel(
                        show: true,
                        alignment: Alignment.topRight,
                        padding: const EdgeInsets.only(right: 5, bottom: 2),
                        style: GoogleFonts.inter(
                            fontSize: 9, color: const Color(0xFF8B5CF6)),
                        labelResolver: (_) => '+1σ',
                      ),
                    ),
                    HorizontalLine(
                      y: mean - stdDev,
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.6),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                      label: HorizontalLineLabel(
                        show: true,
                        alignment: Alignment.topRight,
                        padding: const EdgeInsets.only(right: 5, bottom: 2),
                        style: GoogleFonts.inter(
                            fontSize: 9, color: const Color(0xFF8B5CF6)),
                        labelResolver: (_) => '-1σ',
                      ),
                    ),
                    HorizontalLine(
                      y: mean + 2 * stdDev,
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                      label: HorizontalLineLabel(
                        show: true,
                        alignment: Alignment.topRight,
                        padding: const EdgeInsets.only(right: 5, bottom: 2),
                        style: GoogleFonts.inter(
                            fontSize: 9, color: const Color(0xFFF59E0B)),
                        labelResolver: (_) => '+2σ',
                      ),
                    ),
                    HorizontalLine(
                      y: mean - 2 * stdDev,
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                      label: HorizontalLineLabel(
                        show: true,
                        alignment: Alignment.topRight,
                        padding: const EdgeInsets.only(right: 5, bottom: 2),
                        style: GoogleFonts.inter(
                            fontSize: 9, color: const Color(0xFFF59E0B)),
                        labelResolver: (_) => '-2σ',
                      ),
                    ),
                  ],
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: candles.length / 6,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= 0 &&
                            value.toInt() < candles.length) {
                          final date = candles[value.toInt()].date;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              DateFormat('MMM d').format(date),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF6B7280),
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
                      reservedSize: 50,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '\$${value.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF6B7280),
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                minY: chartMinY,
                maxY: chartMaxY,
                lineBarsData: [
                  LineChartBarData(
                    spots: List.generate(
                      candles.length,
                      (i) => FlSpot(i.toDouble(), candles[i].close),
                    ),
                    isCurved: false,
                    color: const Color(0xFF667EEA),
                    barWidth: 2,
                    dotData: const FlDotData(show: false),
                  ),
                  if (ma.isNotEmpty)
                    LineChartBarData(
                      spots: ma,
                      isCurved: true,
                      color: const Color(0xFFEF4444),
                      barWidth: 1.5,
                      dotData: const FlDotData(show: false),
                      dashArray: [5, 5],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildLegendItem('Close Price', const Color(0xFF667EEA)),
              if (avgPurchaseCost != null)
                _buildLegendItem('Avg Cost', const Color(0xFFFB923C)),
              _buildLegendItem(maLabel, const Color(0xFFEF4444)),
              _buildLegendItem('±1σ', const Color(0xFF8B5CF6)),
              _buildLegendItem('±2σ', const Color(0xFFF59E0B)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriceBoxPlot(StockAnalysis analysis, {String? title}) {
    if (analysis.candles.isEmpty) return const SizedBox.shrink();

    final candles = analysis.candles;
    final bool byQuarter = _selectedDays >= 365;

    // Aggregate closes into weekly or quarterly buckets (preserving order)
    final Map<String, List<double>> bucketMap = {};
    final List<String> bucketOrder = [];

    for (final candle in candles) {
      String key;
      if (byQuarter) {
        final q = ((candle.date.month - 1) ~/ 3) + 1;
        key = "Q$q '${candle.date.year.toString().substring(2)}";
      } else {
        final weekStart =
            candle.date.subtract(Duration(days: candle.date.weekday - 1));
        key = DateFormat('MMM d').format(weekStart);
      }
      if (!bucketMap.containsKey(key)) {
        bucketMap[key] = [];
        bucketOrder.add(key);
      }
      bucketMap[key]!.add(candle.close);
    }

    // Compute 5-number summary per bucket
    double percentile(List<double> sorted, double p) {
      final idx = p * (sorted.length - 1);
      final lo = idx.floor();
      final hi = idx.ceil();
      if (lo == hi) return sorted[lo];
      return sorted[lo] + (sorted[hi] - sorted[lo]) * (idx - lo);
    }

    final List<_BoxPlotData> boxes = [];
    double? prevMedian;
    for (final key in bucketOrder) {
      final prices = List<double>.from(bucketMap[key]!)..sort();
      final med = percentile(prices, 0.5);
      boxes.add(_BoxPlotData(
        label: key,
        min: prices.first,
        q1: percentile(prices, 0.25),
        median: med,
        q3: percentile(prices, 0.75),
        max: prices.last,
        isUp: prevMedian == null || med >= prevMedian,
      ));
      prevMedian = med;
    }

    if (boxes.isEmpty) return const SizedBox.shrink();

    final allMin = boxes.map((b) => b.min).reduce((a, b) => a < b ? a : b);
    final allMax = boxes.map((b) => b.max).reduce((a, b) => a > b ? a : b);
    final range = allMax - allMin;
    final chartMinY = (allMin - range * 0.1).clamp(0.0, double.infinity);
    final chartMaxY = allMax + range * 0.1;

    final int labelInterval = boxes.length > 24
        ? (boxes.length / 8).ceil()
        : boxes.length > 12
            ? 2
            : 1;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  title ??
                      '${analysis.symbol} Price Distribution by ${byQuarter ? 'Quarter' : 'Week'}',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1F2937),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4FF),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  byQuarter ? 'Quarterly' : 'Weekly',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: const Color(0xFF667EEA),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: CustomPaint(
              painter: _BoxPlotPainter(
                boxes: boxes,
                chartMinY: chartMinY,
                chartMaxY: chartMaxY,
                labelInterval: labelInterval,
              ),
              size: Size.infinite,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem('Median Up', const Color(0xFF10B981)),
              const SizedBox(width: 24),
              _buildLegendItem('Median Down', const Color(0xFFEF4444)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFinancials(StockAnalysis analysis, {String? title}) {
    final financials = analysis.financials;
    if (financials == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Financial data not available'),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title ?? 'Key Financials',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 16),
          _buildFinancialRow('P/E Ratio', financials.peRatio),
          _buildFinancialRow('Forward P/E', financials.forwardPE),
          _buildFinancialRow('Price to Book', financials.priceToBook),
          _buildFinancialRow(
            'Dividend Yield',
            financials.dividendYield,
            suffix: '%',
          ),
          _buildFinancialRow('Beta', financials.beta),
          _buildFinancialRow(
            '52-Week High',
            financials.fiftyTwoWeekHigh,
            prefix: '\$',
          ),
          _buildFinancialRow(
            '52-Week Low',
            financials.fiftyTwoWeekLow,
            prefix: '\$',
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialRow(
    String label,
    double? value, {
    String prefix = '',
    String suffix = '',
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF6B7280),
            ),
          ),
          Text(
            value != null
                ? '$prefix${value.toStringAsFixed(2)}$suffix'
                : 'N/A',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceTargetAndRecommendations(StockAnalysis analysis) {
    return Column(
      children: [
        if (analysis.priceTarget != null)
          _buildPriceTarget(analysis),
        if (analysis.priceTarget != null &&
            analysis.recommendations != null)
          const SizedBox(height: 16),
        if (analysis.recommendations != null)
          _buildRecommendations(analysis),
      ],
    );
  }

  Widget _buildPriceTarget(StockAnalysis analysis) {
    final target = analysis.priceTarget!;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analyst Price Target',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
          if (target.numberOfAnalysts != null)
            Text(
              'Based on ${target.numberOfAnalysts} analysts',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: const Color(0xFF6B7280),
              ),
            ),
          const SizedBox(height: 16),
          if (target.targetMean != null)
            _buildFinancialRow(
              'Mean Target',
              target.targetMean,
              prefix: '\$',
            ),
          if (target.targetHigh != null)
            _buildFinancialRow(
              'High Target',
              target.targetHigh,
              prefix: '\$',
            ),
          if (target.targetLow != null)
            _buildFinancialRow(
              'Low Target',
              target.targetLow,
              prefix: '\$',
            ),
        ],
      ),
    );
  }

  Widget _buildRecommendations(StockAnalysis analysis) {
    final recs = analysis.recommendations!;
    final total = recs.buy + recs.hold + recs.sell;

    if (total == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analyst Recommendations',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 16),
          _buildRecommendationBar('Buy', recs.buy, total, Colors.green),
          const SizedBox(height: 8),
          _buildRecommendationBar('Hold', recs.hold, total, Colors.orange),
          const SizedBox(height: 8),
          _buildRecommendationBar('Sell', recs.sell, total, Colors.red),
        ],
      ),
    );
  }

  Widget _buildRecommendationBar(
    String label,
    int count,
    int total,
    Color color,
  ) {
    final percentage = (count / total * 100).toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF6B7280),
              ),
            ),
            Text(
              '$count ($percentage%)',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1F2937),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: count / total,
            minHeight: 8,
            backgroundColor: const Color(0xFFE5E7EB),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(String label, String value, [Color? valueColor]) {
    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: valueColor ?? const Color(0xFF1F2937),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 3,
          color: color,
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: const Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }

  // ──────────────────────────────
  // UTILITY METHODS
  // ──────────────────────────────

  List<FlSpot> _calculateMovingAverage(List<CandleData> candles, int period) {
    if (candles.length < period) return [];

    List<FlSpot> ma = [];
    for (int i = period - 1; i < candles.length; i++) {
      double sum = 0;
      for (int j = 0; j < period; j++) {
        sum += candles[i - j].close;
      }
      ma.add(FlSpot(i.toDouble(), sum / period));
    }
    return ma;
  }

  String _formatMarketCap(double marketCap) {
    if (marketCap >= 1e12) {
      return '\$${(marketCap / 1e12).toStringAsFixed(2)}T';
    } else if (marketCap >= 1e9) {
      return '\$${(marketCap / 1e9).toStringAsFixed(2)}B';
    } else if (marketCap >= 1e6) {
      return '\$${(marketCap / 1e6).toStringAsFixed(2)}M';
    } else {
      return '\$${marketCap.toStringAsFixed(0)}';
    }
  }

  String _formatVolume(double volume) {
    if (volume >= 1e9) {
      return '${(volume / 1e9).toStringAsFixed(2)}B';
    } else if (volume >= 1e6) {
      return '${(volume / 1e6).toStringAsFixed(2)}M';
    } else if (volume >= 1e3) {
      return '${(volume / 1e3).toStringAsFixed(2)}K';
    } else {
      return volume.toStringAsFixed(0);
    }
  }

  double sqrt(double x) {
    if (x < 0) return 0;
    double guess = x / 2;
    for (int i = 0; i < 10; i++) {
      guess = (guess + x / guess) / 2;
    }
    return guess;
  }
}

class _CompareRow {
  final String label;
  final String value1;
  final String value2;

  _CompareRow(this.label, this.value1, this.value2);
}

class _BoxPlotData {
  final String label;
  final double min;
  final double q1;
  final double median;
  final double q3;
  final double max;
  final bool isUp;

  _BoxPlotData({
    required this.label,
    required this.min,
    required this.q1,
    required this.median,
    required this.q3,
    required this.max,
    required this.isUp,
  });
}

class _BoxPlotPainter extends CustomPainter {
  final List<_BoxPlotData> boxes;
  final double chartMinY;
  final double chartMaxY;
  final int labelInterval;

  static const double leftMargin = 58.0;
  static const double rightMargin = 8.0;
  static const double topMargin = 8.0;
  static const double bottomMargin = 38.0;

  _BoxPlotPainter({
    required this.boxes,
    required this.chartMinY,
    required this.chartMaxY,
    required this.labelInterval,
  });

  double _toCanvasY(double value, double totalHeight) {
    final chartHeight = totalHeight - topMargin - bottomMargin;
    final ratio = (value - chartMinY) / (chartMaxY - chartMinY);
    return topMargin + chartHeight * (1.0 - ratio);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final chartWidth = size.width - leftMargin - rightMargin;
    final chartHeight = size.height - topMargin - bottomMargin;

    // Clip to chart area for box drawing
    canvas.save();

    // Border
    final borderPaint = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(
      Rect.fromLTWH(leftMargin, topMargin, chartWidth, chartHeight),
      borderPaint,
    );

    // Horizontal grid lines + Y labels
    const gridCount = 5;
    final gridPaint = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..strokeWidth = 1;

    for (int i = 0; i <= gridCount; i++) {
      final value = chartMinY + (chartMaxY - chartMinY) * i / gridCount;
      final y = _toCanvasY(value, size.height);
      canvas.drawLine(
          Offset(leftMargin, y), Offset(leftMargin + chartWidth, y), gridPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: '\$${value.toStringAsFixed(0)}',
          style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280)),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftMargin - tp.width - 4, y - tp.height / 2));
    }

    // Clip drawing of boxes to chart area
    canvas.clipRect(
        Rect.fromLTWH(leftMargin, topMargin, chartWidth, chartHeight));

    // Box plots
    final slotWidth = chartWidth / boxes.length;
    final rawBoxW = slotWidth * 0.55;
    final boxW = rawBoxW.clamp(4.0, 20.0);

    for (int i = 0; i < boxes.length; i++) {
      final box = boxes[i];
      final cx = leftMargin + slotWidth * i + slotWidth / 2;

      final color =
          box.isUp ? const Color(0xFF10B981) : const Color(0xFFEF4444);

      final yMin = _toCanvasY(box.min, size.height);
      final yQ1 = _toCanvasY(box.q1, size.height);
      final yMed = _toCanvasY(box.median, size.height);
      final yQ3 = _toCanvasY(box.q3, size.height);
      final yMax = _toCanvasY(box.max, size.height);

      final whiskerPaint = Paint()
        ..color = color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      final boxFillPaint = Paint()
        ..color = color.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill;
      final boxBorderPaint = Paint()
        ..color = color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      final medianPaint = Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke;

      // Lower whisker (Q1 → min)
      canvas.drawLine(Offset(cx, yQ1), Offset(cx, yMin), whiskerPaint);
      canvas.drawLine(Offset(cx - boxW / 4, yMin),
          Offset(cx + boxW / 4, yMin), whiskerPaint);

      // IQR box (Q3 top, Q1 bottom — canvas Y is inverted)
      final boxRect =
          Rect.fromLTRB(cx - boxW / 2, yQ3, cx + boxW / 2, yQ1);
      canvas.drawRect(boxRect, boxFillPaint);
      canvas.drawRect(boxRect, boxBorderPaint);

      // Median line
      canvas.drawLine(
          Offset(cx - boxW / 2, yMed), Offset(cx + boxW / 2, yMed), medianPaint);

      // Upper whisker (Q3 → max)
      canvas.drawLine(Offset(cx, yQ3), Offset(cx, yMax), whiskerPaint);
      canvas.drawLine(Offset(cx - boxW / 4, yMax),
          Offset(cx + boxW / 4, yMax), whiskerPaint);
    }

    canvas.restore();

    // X-axis labels (drawn after restore so they appear below clip area)
    for (int i = 0; i < boxes.length; i++) {
      if (i % labelInterval != 0) continue;
      final cx = leftMargin + slotWidth * i + slotWidth / 2;
      final tp = TextPainter(
        text: TextSpan(
          text: boxes[i].label,
          style: const TextStyle(fontSize: 9, color: Color(0xFF6B7280)),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(
          canvas,
          Offset(cx - tp.width / 2,
              topMargin + chartHeight + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _BoxPlotPainter old) =>
      old.boxes != boxes ||
      old.chartMinY != chartMinY ||
      old.chartMaxY != chartMaxY ||
      old.labelInterval != labelInterval;
}
