class StockHolding {
  final String symbol;
  final String stockName;
  final int quantity;
  final double avgCost;
  final double currentPrice;
  final double totalValue;
  final double gainLoss;
  final double gainLossPercent;
  final DateTime? purchaseDate;
  final String? holdTime;
  final double? cagr;
  final String? sector;
  final String? industry;
  final double? beta;

  StockHolding({
    required this.symbol,
    required this.stockName,
    required this.quantity,
    required this.avgCost,
    required this.currentPrice,
    required this.totalValue,
    required this.gainLoss,
    required this.gainLossPercent,
    this.purchaseDate,
    this.holdTime,
    this.cagr,
    this.sector,
    this.industry,
    this.beta,
  });

  factory StockHolding.fromJson(Map<String, dynamic> json) {
    return StockHolding(
      symbol: json['symbol'] ?? '',
      stockName: json['stockName'] ?? '',
      quantity: json['quantity']?.toInt() ?? 0,
      avgCost: json['avgCost']?.toDouble() ?? 0.0,
      currentPrice: json['currentPrice']?.toDouble() ?? 0.0,
      totalValue: json['totalValue']?.toDouble() ?? 0.0,
      gainLoss: json['gainLoss']?.toDouble() ?? 0.0,
      gainLossPercent: json['gainLossPercent']?.toDouble() ?? 0.0,
      purchaseDate: json['purchaseDate'] != null 
          ? DateTime.parse(json['purchaseDate'])
          : null,
      holdTime: json['holdTime'],
      cagr: json['cagr']?.toDouble(),
      sector: json['sector'],
      industry: json['industry'],
      beta: json['beta']?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'stockName': stockName,
      'quantity': quantity,
      'avgCost': avgCost,
      'currentPrice': currentPrice,
      'totalValue': totalValue,
      'gainLoss': gainLoss,
      'gainLossPercent': gainLossPercent,
      'purchaseDate': purchaseDate?.toIso8601String(),
      'holdTime': holdTime,
      'cagr': cagr,
      'sector': sector,
      'industry': industry,
      'beta': beta,
    };
  }
}