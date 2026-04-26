import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/portfolio.dart';
import '../models/stock_analysis.dart';
import '../models/earnings_calendar.dart';

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:8000',
  );

  static Future<List<Portfolio>> uploadPortfolioFile(
      Uint8List fileBytes, String fileName) async {
    try {
      var uri = Uri.parse('$baseUrl/upload-portfolio');
      var request = http.MultipartRequest('POST', uri);

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: fileName,
        ),
      );

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        Map<String, dynamic> responseData = json.decode(response.body);
        List<dynamic> portfoliosJson = responseData['portfolios'];
        return portfoliosJson
            .map((portfolioJson) => Portfolio.fromJson(portfolioJson))
            .toList();
      } else {
        throw Exception('Failed to upload file: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error uploading file: $e');
    }
  }

  static Future<Portfolio> getPortfolioDetails(
    String portfolioName, {
    String sortBy = 'symbol',
    String sortOrder = 'asc',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/portfolio/$portfolioName').replace(
        queryParameters: {
          'sort_by': sortBy,
          'sort_order': sortOrder,
        },
      );
      
      final response = await http.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        Map<String, dynamic> responseData = json.decode(response.body);
        return Portfolio.fromJson(responseData);
      } else {
        throw Exception('Failed to get portfolio details: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting portfolio details: $e');
    }
  }

  static Future<List<Portfolio>> getAllPortfolios() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/portfolios'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> responseData = json.decode(response.body);
        return responseData
            .map((portfolioJson) => Portfolio.fromJson(portfolioJson))
            .toList();
      } else {
        throw Exception('Failed to get portfolios: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting portfolios: $e');
    }
  }

  static Future<Portfolio> refreshPortfolioPrices(
    String portfolioName, {
    String sortBy = 'symbol',
    String sortOrder = 'asc',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/portfolio/$portfolioName/refresh-prices').replace(
        queryParameters: {
          'sort_by': sortBy,
          'sort_order': sortOrder,
        },
      );
      
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        Map<String, dynamic> responseData = json.decode(response.body);
        return Portfolio.fromJson(responseData);
      } else {
        throw Exception('Failed to refresh portfolio prices: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error refreshing portfolio prices: $e');
    }
  }

  static Future<Map<String, dynamic>> getStockQuote(String symbol) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/stock-quote/$symbol'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to get stock quote: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting stock quote: $e');
    }
  }

  static Future<StockAnalysis> getStockAnalysis(
    String symbol, {
    int days = 365,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/stock-analysis/$symbol').replace(
        queryParameters: {
          'days': days.toString(),
        },
      );

      final response = await http.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        Map<String, dynamic> responseData = json.decode(response.body);
        return StockAnalysis.fromJson(responseData);
      } else {
        throw Exception('Failed to get stock analysis: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting stock analysis: $e');
    }
  }

  static Future<Map<String, dynamic>> compareStocks(
    String symbol1,
    String symbol2, {
    int days = 365,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/compare-stocks').replace(
        queryParameters: {
          'symbol1': symbol1,
          'symbol2': symbol2,
          'days': days.toString(),
        },
      );

      final response = await http.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return {
          'stock1': StockAnalysis.fromJson(data['stock1']),
          'stock2': StockAnalysis.fromJson(data['stock2']),
          'riskFreeRate': (data['riskFreeRate'] as num?)?.toDouble(),
          'marketReturn': (data['marketReturn'] as num?)?.toDouble(),
        };
      } else {
        throw Exception('Failed to compare stocks: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error comparing stocks: $e');
    }
  }

  static Future<List<PortfolioStock>> getPortfolioStocks() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/portfolio-stocks'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> responseData = json.decode(response.body);
        return responseData
            .map((stockJson) => PortfolioStock.fromJson(stockJson))
            .toList();
      } else {
        throw Exception('Failed to get portfolio stocks: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting portfolio stocks: $e');
    }
  }

  static Future<List<EarningsEvent>> getEarningsCalendar() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/earnings-calendar'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> responseData = json.decode(response.body);
        return responseData
            .map((e) => EarningsEvent.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Failed to get earnings calendar: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting earnings calendar: $e');
    }
  }
}