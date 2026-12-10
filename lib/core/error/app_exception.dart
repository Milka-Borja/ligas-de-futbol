import 'package:flutter/foundation.dart';

class AppException implements Exception {
  final String userMessage;
  final String technicalType;
  final int? statusCode;
  final Object? rawError;

  const AppException({
    required this.userMessage,
    required this.technicalType,
    this.statusCode,
    this.rawError,
  });

  @override
  String toString() =>
      'AppException(type: $technicalType, statusCode: $statusCode, message: $userMessage)';
}

class ErrorLogger {
  ErrorLogger._();

  static void logTechnicalError({
    required String technicalType,
    int? statusCode,
    String? details,
    Object? error,
  }) {
    debugPrint(
      '[API ERROR] type=$technicalType | statusCode=${statusCode ?? 'N/A'} | '
      'details=${details ?? 'sin detalle'} | error=$error',
    );
  }
}
