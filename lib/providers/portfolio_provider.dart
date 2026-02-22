import 'package:flutter/foundation.dart';
import '../models/portfolio.dart';
import '../services/api_service.dart';

class PortfolioProvider with ChangeNotifier {
  List<Portfolio> _portfolios = [];
  Portfolio? _selectedPortfolio;
  bool _isLoading = false;
  String _errorMessage = '';

  List<Portfolio> get portfolios => _portfolios;
  Portfolio? get selectedPortfolio => _selectedPortfolio;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = '';
    notifyListeners();
  }

  Future<void> uploadPortfolioFile(Uint8List fileBytes, String fileName) async {
    setLoading(true);
    clearError();

    try {
      _portfolios = await ApiService.uploadPortfolioFile(fileBytes, fileName);
      notifyListeners();
    } catch (e) {
      setError(e.toString());
    } finally {
      setLoading(false);
    }
  }

  Future<void> loadAllPortfolios() async {
    setLoading(true);
    clearError();

    try {
      _portfolios = await ApiService.getAllPortfolios();
      notifyListeners();
    } catch (e) {
      setError(e.toString());
    } finally {
      setLoading(false);
    }
  }

  Future<void> selectPortfolio(String portfolioName) async {
    setLoading(true);
    clearError();

    try {
      _selectedPortfolio = await ApiService.getPortfolioDetails(portfolioName);
      notifyListeners();
    } catch (e) {
      setError(e.toString());
    } finally {
      setLoading(false);
    }
  }

  void clearSelectedPortfolio() {
    _selectedPortfolio = null;
    notifyListeners();
  }

  double get totalPortfolioValue {
    return _portfolios.fold(0.0, (sum, portfolio) => sum + portfolio.totalValue);
  }

  double get totalGainLoss {
    return _portfolios.fold(0.0, (sum, portfolio) => sum + portfolio.totalGainLoss);
  }
}