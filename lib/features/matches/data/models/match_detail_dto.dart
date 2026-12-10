import '../../domain/entities/match_detail.dart';
import 'match_dto.dart';

class MatchDetailDto {
  const MatchDetailDto(this.detail);

  final MatchDetail detail;

  factory MatchDetailDto.fromJson(Object? value) {
    final match = MatchDto.fromJson(value).summary;
    if (value is! Map<String, dynamic>) {
      throw const FormatException('El detalle debe ser un objeto');
    }
    final area = value['area'];
    if (area is! Map<String, dynamic> ||
        area['name'] is! String ||
        (area['name'] as String).trim().isEmpty) {
      throw const FormatException('area.name debe ser una cadena no vacía');
    }
    final matchday = value['matchday'];
    if (matchday != null && (matchday is! int || matchday <= 0)) {
      throw const FormatException(
        'matchday debe ser un entero positivo o null',
      );
    }
    final venue = value['venue'];
    if (venue != null && venue is! String) {
      throw const FormatException('venue debe ser una cadena o null');
    }
    return MatchDetailDto(
      MatchDetail(
        match: match,
        country: area['name'] as String,
        matchday: matchday as int?,
        venue: venue == null || venue.trim().isEmpty ? null : venue.trim(),
      ),
    );
  }
}
