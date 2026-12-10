import 'package:dio/dio.dart';

import '../error/app_exception.dart';
import 'api_constants.dart';

class DioClient {
  late final Dio dio;

  DioClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        sendTimeout: ApiConstants.sendTimeout,
        headers: {'Accept': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.uri.origin == Uri.parse(ApiConstants.baseUrl).origin &&
              ApiConstants.apiKey.isNotEmpty) {
            options.headers[ApiConstants.authHeaderKey] = ApiConstants.apiKey;
          }
          return handler.next(options);
        },
        onError: (DioException exception, handler) {
          final appException = mapDioException(exception);
          ErrorLogger.logTechnicalError(
            technicalType: appException.technicalType,
            statusCode: appException.statusCode,
            details: exception.message,
            error: exception.error,
          );
          return handler.reject(
            DioException(
              requestOptions: exception.requestOptions,
              response: exception.response,
              type: exception.type,
              error: appException,
              message: appException.userMessage,
            ),
          );
        },
      ),
    );
  }

  static AppException mapDioException(DioException exception) {
    final statusCode = exception.response?.statusCode;

    if (exception.error is FormatException) {
      return AppException(
        userMessage:
            'La información recibida no es válida. Intenta nuevamente.',
        technicalType: 'invalid_response',
        statusCode: statusCode,
        rawError: exception,
      );
    }

    switch (exception.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout: // <-- Nuevo caso agregado
        return AppException(
          userMessage:
              'La conexión tardó demasiado en responder. Intenta nuevamente.',
          technicalType: exception.type.name,
          statusCode: statusCode,
          rawError: exception,
        );
      case DioExceptionType.connectionError:
        return AppException(
          userMessage:
              'No hay conexión a internet o el servidor no está disponible.',
          technicalType: exception.type.name,
          statusCode: statusCode,
          rawError: exception,
        );
      case DioExceptionType.badResponse:
        if (statusCode == 429) {
          return AppException(
            userMessage: 'Se alcanzó el límite de consultas permitidas. Espera un momento e intenta de nuevo.',
            technicalType: 'rate_limit_exceeded',
            statusCode: statusCode,
            rawError: exception,
          );
        }
        return AppException(
          userMessage: 'No se pudo obtener la información de los partidos en este momento.',
          technicalType: 'bad_response',
          statusCode: statusCode,
          rawError: exception,
        );
      default: // <-- Cubre badCertificate, cancel, unknown y futuros enum values
        return AppException(
          userMessage:
              'Ocurrió un problema inesperado al consultar los partidos.',
          technicalType: exception.type.name,
          statusCode: statusCode,
          rawError: exception,
        );
    }
  }
}
