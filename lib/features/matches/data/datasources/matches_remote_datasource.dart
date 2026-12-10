import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../models/match_detail_dto.dart';
import '../models/match_dto.dart';

class MatchesRemoteDatasource {
  const MatchesRemoteDatasource(this.dio);

  final Dio dio;

  Future<List<MatchDto>> getMatchesByDate(String date) async {
    final parsed = DateTime.tryParse(date);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) ||
        parsed == null ||
        _formatDate(parsed) != date) {
      throw ArgumentError.value(date, 'date', 'Debe tener formato YYYY-MM-DD');
    }
    final localStart = DateTime(parsed.year, parsed.month, parsed.day);
    final localEnd = DateTime(parsed.year, parsed.month, parsed.day + 1);
    // La API trabaja en días UTC: se pide un día antes y uno después (fechas
    // calendario locales) y se filtra por día local para cubrir cualquier
    // desfase horario.
    final queryParameters = {
      'dateFrom': _formatDate(
        DateTime(parsed.year, parsed.month, parsed.day - 1),
      ),
      'dateTo': _formatDate(localEnd),
    };
    return _request(ApiConstants.matchesEndpoint, (data) {
      if (data is! Map<String, dynamic> || data['matches'] is! List) {
        throw const FormatException(
          'La respuesta no contiene una lista matches',
        );
      }
      final all = (data['matches'] as List)
          .map((match) => MatchDto.fromJson(match))
          .toList();
      final result = all.where((match) {
        final kickoff = match.summary.kickoff.toLocal();
        return !kickoff.isBefore(localStart) && kickoff.isBefore(localEnd);
      }).toList();
      debugPrint(
        '[Matches] fecha=$date recibidos=${all.length} '
        'tras filtro local=${result.length}',
      );
      return result;
    }, queryParameters: queryParameters);
  }

  Future<MatchDetailDto> getMatchDetail(int matchId) {
    if (matchId <= 0) {
      throw ArgumentError.value(matchId, 'matchId', 'Debe ser positivo');
    }
    return _request('${ApiConstants.matchesEndpoint}/$matchId', (data) {
      final detail = MatchDetailDto.fromJson(data);
      if (detail.detail.match.id != matchId) {
        throw const FormatException('El ID del partido no coincide');
      }
      return detail;
    });
  }

  Future<T> _request<T>(
    String path,
    T Function(Object?) parse, {
    Map<String, dynamic>? queryParameters,
  }) async {
    Response<dynamic>? response;
    try {
      response = await dio.get<dynamic>(path, queryParameters: queryParameters);
      debugPrint(
        '[Matches] GET ${response.requestOptions.uri} '
        'queryParameters=$queryParameters status=${response.statusCode}',
      );
      return parse(response.data);
    } on DioException catch (error) {
      if (error.error is AppException) {
        throw error.error as AppException;
      }
      final mapped = DioClient.mapDioException(error);
      ErrorLogger.logTechnicalError(
        technicalType: mapped.technicalType,
        statusCode: mapped.statusCode,
        details: error.message,
        error: error.error,
      );
      throw mapped;
    } on FormatException catch (error) {
      throw _invalidResponse(error, response?.statusCode);
    }
  }

  static String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static AppException _invalidResponse(FormatException error, int? statusCode) {
    ErrorLogger.logTechnicalError(
      technicalType: 'invalid_response',
      statusCode: statusCode,
      details: error.message,
      error: error,
    );
    return AppException(
      userMessage: 'La información recibida no es válida. Intenta nuevamente.',
      technicalType: 'invalid_response',
      statusCode: statusCode,
      rawError: error,
    );
  }
}
