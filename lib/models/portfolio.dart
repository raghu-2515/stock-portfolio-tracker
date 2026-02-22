import 'stock_holding.dart';

class Portfolio {
  final String portfolioName;
  final List<StockHolding> holdings;
  final double totalValue;
  final double totalGainLoss;
  final double percentageChange;
  final double? weightedBeta;
  final List<HistoricalDataPoint> historicalData;

  Portfolio({
    required this.portfolioName,
    required this.holdings,
    required this.totalValue,
    required this.totalGainLoss,
    required this.percentageChange,
    this.weightedBeta,
    this.historicalData = const [],
  });

  factory Portfolio.fromJson(Map<String, dynamic> json) {
    return Portfolio(
      portfolioName: json['portfolioName'] ?? '',
      holdings: (json['holdings'] as List<dynamic>?)
              ?.map((holding) => StockHolding.fromJson(holding))
              .toList() ??
          [],
      totalValue: json['totalValue']?.toDouble() ?? 0.0,
      totalGainLoss: json['totalGainLoss']?.toDouble() ?? 0.0,
      percentageChange: json['percentageChange']?.toDouble() ?? 0.0,
      weightedBeta: json['weightedBeta']?.toDouble(),
      historicalData: (json['historicalData'] as List<dynamic>?)
              ?.map((data) => HistoricalDataPoint.fromJson(data))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'portfolioName': portfolioName,
      'holdings': holdings.map((holding) => holding.toJson()).toList(),
      'totalValue': totalValue,
      'totalGainLoss': totalGainLoss,
      'percentageChange': percentageChange,
      'weightedBeta': weightedBeta,
      'historicalData': historicalData.map((data) => data.toJson()).toList(),
    };
  }
}

class HistoricalDataPoint {
  final DateTime date;
  final double value;

  HistoricalDataPoint({
    required this.date,
    required this.value,
  });

  factory HistoricalDataPoint.fromJson(Map<String, dynamic> json) {
    return HistoricalDataPoint(
      date: DateTime.parse(json['date']),
      value: json['value']?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'value': value,
    };
  }
}