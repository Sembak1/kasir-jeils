import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  PreferencesService._();
  static final PreferencesService instance = PreferencesService._();

  static const String _keyQrisPayload = 'kasir_jeils_qris_payload_v1';
  static const String _keyPaperSize = 'kasir_jeils_paper_size_v2';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _store async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<String> getQrisPayload() async {
    final prefs = await _store;
    return prefs.getString(_keyQrisPayload) ?? '';
  }

  Future<void> setQrisPayload(String payload) async {
    final prefs = await _store;
    final trimmed = payload.trim();
    if (trimmed.isEmpty) {
      await prefs.remove(_keyQrisPayload);
    } else {
      await prefs.setString(_keyQrisPayload, trimmed);
    }
  }

  Future<String> getPaperSize() async {
    final prefs = await _store;
    final value = prefs.getString(_keyPaperSize);
    return value == '80mm' ? '80mm' : '58mm';
  }

  Future<void> setPaperSize(String size) async {
    final prefs = await _store;
    final normalized = size == '80mm' ? '80mm' : '58mm';
    await prefs.setString(_keyPaperSize, normalized);
  }
}
