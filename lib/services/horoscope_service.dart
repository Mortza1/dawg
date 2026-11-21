import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class HoroscopeService {
  static const String _sign = 'virgo';
  static const String _baseUrl = 'https://freehoroscopeapi.com/api/v1/get-horoscope/daily';

  Future<String?> getDailyHoroscope() async {
    try {
      final uri = Uri.parse('$_baseUrl?sign=$_sign');
      final response = await http.get(uri, headers: {'Accept': 'application/json'});
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Primary path: data.data.horoscope (tested and confirmed)
        final horoscope = data['data']?['horoscope']?.toString() ??
               data['horoscope']?.toString() ??
               data['description']?.toString() ??
               data['text']?.toString();
        if (horoscope == null) {
          debugPrint('[DAWG Horoscope] Unexpected response shape: ${response.body.substring(0, 200)}');
        }
        return horoscope;
      } else {
        debugPrint('[DAWG Horoscope] HTTP ${response.statusCode}: ${response.body.substring(0, 200)}');
      }
    } catch (e) {
      debugPrint('[DAWG Horoscope] Error: $e');
    }
    return null;
  }
}
