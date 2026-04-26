class EarningsEvent {
  final String symbol;
  final String stockName;
  final String earningsDate;
  final String? earningsDateEnd;
  final double? epsEstimate;
  final double? revenueEstimate;

  EarningsEvent({
    required this.symbol,
    required this.stockName,
    required this.earningsDate,
    this.earningsDateEnd,
    this.epsEstimate,
    this.revenueEstimate,
  });

  factory EarningsEvent.fromJson(Map<String, dynamic> json) {
    return EarningsEvent(
      symbol: json['symbol'] as String,
      stockName: json['stockName'] as String,
      earningsDate: json['earningsDate'] as String,
      earningsDateEnd: json['earningsDateEnd'] as String?,
      epsEstimate: (json['epsEstimate'] as num?)?.toDouble(),
      revenueEstimate: (json['revenueEstimate'] as num?)?.toDouble(),
    );
  }
}
