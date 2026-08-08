import 'package:flutter/foundation.dart';
import '../models/portfolio.dart';
import '../services/api_service.dart';
import '../services/portfolio_storage_service.dart';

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
      await PortfolioStorageService.saveFile(fileBytes, fileName);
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
      if (_portfolios.isEmpty) {
        // Backend restarted and lost its in-memory data; restore from the
        // Excel file saved in the browser on the last upload.
        final saved = await PortfolioStorageService.getSavedFile();
        if (saved != null) {
          _portfolios =
              await ApiService.uploadPortfolioFile(saved.bytes, saved.fileName);
        }
      }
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

  double? get totalDailyChange {
    final values =
        _portfolios.map((p) => p.dailyChange).whereType<double>().toList();
    if (values.isEmpty) return null;
    return values.fold(0.0, (sum, v) => sum! + v);
  }

  double? get totalYtdChange {
    final values =
        _portfolios.map((p) => p.ytdChange).whereType<double>().toList();
    if (values.isEmpty) return null;
    return values.fold(0.0, (sum, v) => sum! + v);
  }
}