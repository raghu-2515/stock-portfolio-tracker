class CompanyProfile {
  final String symbol;
  final String? longName;
  final String? industry;
  final String? sector;
  final String? country;
  final String? website;
  final double? marketCap;
  final String? currency;
  final String? description;

  CompanyProfile({
    required this.symbol,
    this.longName,
    this.industry,
    this.sector,
    this.country,
    this.website,
    this.marketCap,
    this.currency,
    this.description,
  });

  factory CompanyProfile.fromJson(Map<String, dynamic> json) {
    return CompanyProfile(
      symbol: json['symbol'] ?? '',
      longName: json['longName'],
      industry: json['industry'],
      sector: json['sector'],
      country: json['country'],
      website: json['website'],
      marketCap: json['marketCap']?.toDouble(),
      currency: json['currency'],
      description: json['description'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'longName': longName,
      'industry': industry,
      'sector': sector,
      'country': country,
      'website': website,
      'marketCap': marketCap,
      'currency': currency,
      'description': description,
    };
  }
}

class StockQuoteDetailed {
  final String symbol;
  final double currentPrice;
  final double change;
  final double changePercent;
  final double high;
  final double low;
  final double open;
  final double previousClose;
  final int? volume;
  final double? purchasePrice;
  final double? ytdChangePercent;
  final double? oneYearChangePercent;
  final double? fiveYearChangePercent;

  StockQuoteDetailed({
    required this.symbol,
    required this.currentPrice,
    required this.change,
    required this.changePercent,
    required this.high,
    required this.low,
    required this.open,
    required this.previousClose,
    this.volume,
    this.purchasePrice,
    this.ytdChangePercent,
    this.oneYearChangePercent,
    this.fiveYearChangePercent,
  });

  factory StockQuoteDetailed.fromJson(Map<String, dynamic> json) {
    return StockQuoteDetailed(
      symbol: json['symbol'] ?? '',
      currentPrice: json['currentPrice']?.toDouble() ?? 0.0,
      change: json['change']?.toDouble() ?? 0.0,
      changePercent: json['changePercent']?.toDouble() ?? 0.0,
      high: json['high']?.toDouble() ?? 0.0,
      low: json['low']?.toDouble() ?? 0.0,
      open: json['open']?.toDouble() ?? 0.0,
      previousClose: json['previousClose']?.toDouble() ?? 0.0,
      volume: json['volume']?.toInt(),
      purchasePrice: json['purchasePrice']?.toDouble(),
      ytdChangePercent: json['ytdChangePercent']?.toDouble(),
      oneYearChangePercent: json['oneYearChangePercent']?.toDouble(),
      fiveYearChangePercent: json['fiveYearChangePercent']?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'currentPrice': currentPrice,
      'change': change,
      'changePercent': changePercent,
      'high': high,
      'low': low,
      'open': open,
      'previousClose': previousClose,
      'volume': volume,
    };
  }
}

class PriceTarget {
  final double? targetMean;
  final double? targetHigh;
  final double? targetLow;
  final int? numberOfAnalysts;

  PriceTarget({
    this.targetMean,
    this.targetHigh,
    this.targetLow,
    this.numberOfAnalysts,
  });

  factory PriceTarget.fromJson(Map<String, dynamic> json) {
    return PriceTarget(
      targetMean: json['targetMean']?.toDouble(),
      targetHigh: json['targetHigh']?.toDouble(),
      targetLow: json['targetLow']?.toDouble(),
      numberOfAnalysts: json['numberOfAnalysts']?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'targetMean': targetMean,
      'targetHigh': targetHigh,
      'targetLow': targetLow,
      'numberOfAnalysts': numberOfAnalysts,
    };
  }
}

class RecommendationTrend {
  final int buy;
  final int hold;
  final int sell;

  RecommendationTrend({
    required this.buy,
    required this.hold,
    required this.sell,
  });

  factory RecommendationTrend.fromJson(Map<String, dynamic> json) {
    return RecommendationTrend(
      buy: json['buy']?.toInt() ?? 0,
      hold: json['hold']?.toInt() ?? 0,
      sell: json['sell']?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'buy': buy,
      'hold': hold,
      'sell': sell,
    };
  }
}

class BasicFinancials {
  final double? peRatio;
  final double? forwardPE;
  final double? priceToBook;
  final double? dividendYield;
  final double? beta;
  final double? fiftyTwoWeekHigh;
  final double? fiftyTwoWeekLow;
  final double? marketCap;

  BasicFinancials({
    this.peRatio,
    this.forwardPE,
    this.priceToBook,
    this.dividendYield,
    this.beta,
    this.fiftyTwoWeekHigh,
    this.fiftyTwoWeekLow,
    this.marketCap,
  });

  factory BasicFinancials.fromJson(Map<String, dynamic> json) {
    return BasicFinancials(
      peRatio: json['peRatio']?.toDouble(),
      forwardPE: json['forwardPE']?.toDouble(),
      priceToBook: json['priceToBook']?.toDouble(),
      dividendYield: json['dividendYield']?.toDouble(),
      beta: json['beta']?.toDouble(),
      fiftyTwoWeekHigh: json['fiftyTwoWeekHigh']?.toDouble(),
      fiftyTwoWeekLow: json['fiftyTwoWeekLow']?.toDouble(),
      marketCap: json['marketCap']?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'peRatio': peRatio,
      'forwardPE': forwardPE,
      'priceToBook': priceToBook,
      'dividendYield': dividendYield,
      'beta': beta,
      'fiftyTwoWeekHigh': fiftyTwoWeekHigh,
      'fiftyTwoWeekLow': fiftyTwoWeekLow,
      'marketCap': marketCap,
    };
  }
}

class CandleData {
  final int timestamp;
  final double open;
  final double high;
  final double low;
  final double close;
  final int volume;

  CandleData({
    required this.timestamp,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  factory CandleData.fromJson(Map<String, dynamic> json) {
    return CandleData(
      timestamp: json['timestamp']?.toInt() ?? 0,
      open: json['open']?.toDouble() ?? 0.0,
      high: json['high']?.toDouble() ?? 0.0,
      low: json['low']?.toDouble() ?? 0.0,
      close: json['close']?.toDouble() ?? 0.0,
      volume: json['volume']?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp,
      'open': open,
      'high': high,
      'low': low,
      'close': close,
      'volume': volume,
    };
  }

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
}

class CAPMData {
  final double? riskFreeRate;
  final double? marketReturn;
  final double? beta;
  final double? dividendYield;
  final double? capmReturn;
  final double? expectedReturn;
  final double? currentPrice;
  final double? targetPrice;
  final double? potentialUpside;
  final double? debtToEquity;

  CAPMData({
    this.riskFreeRate,
    this.marketReturn,
    this.beta,
    this.dividendYield,
    this.capmReturn,
    this.expectedReturn,
    this.currentPrice,
    this.targetPrice,
    this.potentialUpside,
    this.debtToEquity,
  });

  factory CAPMData.fromJson(Map<String, dynamic> json) {
    return CAPMData(
      riskFreeRate: json['riskFreeRate']?.toDouble(),
      marketReturn: json['marketReturn']?.toDouble(),
      beta: json['beta']?.toDouble(),
      dividendYield: json['dividendYield']?.toDouble(),
      capmReturn: json['capmReturn']?.toDouble(),
      expectedReturn: json['expectedReturn']?.toDouble(),
      currentPrice: json['currentPrice']?.toDouble(),
      targetPrice: json['targetPrice']?.toDouble(),
      potentialUpside: json['potentialUpside']?.toDouble(),
      debtToEquity: json['debtToEquity']?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'riskFreeRate': riskFreeRate,
      'marketReturn': marketReturn,
      'beta': beta,
      'dividendYield': dividendYield,
      'capmReturn': capmReturn,
      'expectedReturn': expectedReturn,
      'currentPrice': currentPrice,
      'targetPrice': targetPrice,
      'potentialUpside': potentialUpside,
      'debtToEquity': debtToEquity,
    };
  }
}

class StockAnalysis {
  final String symbol;
  final CompanyProfile companyProfile;
  final StockQuoteDetailed quote;
  final PriceTarget? priceTarget;
  final RecommendationTrend? recommendations;
  final BasicFinancials? financials;
  final List<CandleData> candles;
  final CAPMData? capmData;

  StockAnalysis({
    required this.symbol,
    required this.companyProfile,
    required this.quote,
    this.priceTarget,
    this.recommendations,
    this.financials,
    required this.candles,
    this.capmData,
  });

  factory StockAnalysis.fromJson(Map<String, dynamic> json) {
    return StockAnalysis(
      symbol: json['symbol'] ?? '',
      companyProfile: CompanyProfile.fromJson(json['companyProfile'] ?? {}),
      quote: StockQuoteDetailed.fromJson(json['quote'] ?? {}),
      priceTarget: json['priceTarget'] != null
          ? PriceTarget.fromJson(json['priceTarget'])
          : null,
      recommendations: json['recommendations'] != null
          ? RecommendationTrend.fromJson(json['recommendations'])
          : null,
      financials: json['financials'] != null
          ? BasicFinancials.fromJson(json['financials'])
          : null,
      candles: (json['candles'] as List<dynamic>?)
              ?.map((c) => CandleData.fromJson(c))
              .toList() ??
          [],
      capmData: json['capmData'] != null
          ? CAPMData.fromJson(json['capmData'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'companyProfile': companyProfile.toJson(),
      'quote': quote.toJson(),
      'priceTarget': priceTarget?.toJson(),
      'recommendations': recommendations?.toJson(),
      'financials': financials?.toJson(),
      'candles': candles.map((c) => c.toJson()).toList(),
      'capmData': capmData?.toJson(),
    };
  }
}

class PortfolioStock {
  final String symbol;
  final String name;

  PortfolioStock({
    required this.symbol,
    required this.name,
  });

  factory PortfolioStock.fromJson(Map<String, dynamic> json) {
    return PortfolioStock(
      symbol: json['symbol'] ?? '',
      name: json['name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'name': name,
    };
  }
}
