import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'https://api.football-data.org/v4';
  static const String matchesEndpoint = '/matches';

  // Header de autenticación de football-data.org
  static const String authHeaderKey = 'X-Auth-Token';

  static String get apiKey => dotenv.env['FOOTBALL_API_KEY'] ?? '';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 10);
}
