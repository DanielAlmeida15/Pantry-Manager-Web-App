import 'package:http/http.dart' as http;
import 'dart:convert';

class AppConfig {
  static String serverUrl = '';

  static Future<void> load() async {
    try {
      final response = await http.get(Uri.parse('config.json'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        serverUrl = data['serverUrl'] ?? '';
      }
    } catch (_) {
      // falls back to empty string (same origin)
    }
  }
}
