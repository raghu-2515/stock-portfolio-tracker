import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';

class SavedPortfolioFile {
  final Uint8List bytes;
  final String fileName;

  SavedPortfolioFile({required this.bytes, required this.fileName});
}

class PortfolioStorageService {
  static const String _fileKey = 'saved_portfolio_file';
  static const String _fileNameKey = 'saved_portfolio_file_name';

  static Future<void> saveFile(Uint8List bytes, String fileName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fileKey, base64Encode(bytes));
    await prefs.setString(_fileNameKey, fileName);
  }

  static Future<SavedPortfolioFile?> getSavedFile() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_fileKey);
    final fileName = prefs.getString(_fileNameKey);
    if (encoded == null || fileName == null) return null;
    try {
      return SavedPortfolioFile(
        bytes: base64Decode(encoded),
        fileName: fileName,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_fileKey);
    await prefs.remove(_fileNameKey);
  }
}
