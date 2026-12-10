import '../../domain/entities/match_summary.dart';

class MatchDto {
  const MatchDto(this.summary);

  final MatchSummary summary;

  factory MatchDto.fromJson(Object? value) {
    final json = _object(value, 'partido');
    final competition = _object(json['competition'], 'competition');
    final homeTeam = _object(json['homeTeam'], 'homeTeam');
    final awayTeam = _object(json['awayTeam'], 'awayTeam');
    final area = json['area'] == null ? null : _object(json['area'], 'area');
    final id = json['id'];
    if (id is! int || id <= 0) {
      throw const FormatException('id de partido inválido');
    }
    final leagueId = competition['id'];
    if (leagueId is! int || leagueId <= 0) {
      throw const FormatException('competition.id inválido');
    }

    final dateText = _string(json['utcDate'], 'utcDate');
    if (!RegExp(
      r'(Z|[+-]\d{2}:\d{2})$',
      caseSensitive: false,
    ).hasMatch(dateText)) {
      throw const FormatException('utcDate no incluye zona horaria');
    }
    final kickoff = DateTime.tryParse(dateText);
    if (kickoff == null) {
      throw const FormatException('utcDate inválido');
    }

    final status = _string(json['status'], 'status');
    const knownStatuses = {
      'SCHEDULED',
      'TIMED',
      'IN_PLAY',
      'PAUSED',
      'FINISHED',
      'SUSPENDED',
      'POSTPONED',
      'CANCELLED',
      'AWARDED',
    };
    if (!knownStatuses.contains(status)) {
      throw FormatException('Estado de partido desconocido: $status');
    }
    final score = json['score'] == null
        ? <String, dynamic>{}
        : _object(json['score'], 'score');
    final fullTime = score['fullTime'] == null
        ? <String, dynamic>{}
        : _object(score['fullTime'], 'score.fullTime');
    final homeScore = _score(fullTime['home'], 'score.fullTime.home');
    final awayScore = _score(fullTime['away'], 'score.fullTime.away');
    if ((homeScore == null) != (awayScore == null)) {
      throw const FormatException('Marcador incompleto');
    }
    return MatchDto(
      MatchSummary(
        id: id,
        leagueId: leagueId,
        leagueName: _string(competition['name'], 'competition.name'),
        homeTeam: _string(homeTeam['name'], 'homeTeam.name'),
        awayTeam: _string(awayTeam['name'], 'awayTeam.name'),
        kickoff: kickoff,
        status: status,
        homeScore: homeScore,
        awayScore: awayScore,
        homeCrest: _optionalString(homeTeam['crest'], 'homeTeam.crest'),
        awayCrest: _optionalString(awayTeam['crest'], 'awayTeam.crest'),
        competitionEmblem: _optionalString(
          competition['emblem'],
          'competition.emblem',
        ),
        countryFlag: _optionalString(area?['flag'], 'area.flag'),
      ),
    );
  }

  static Map<String, dynamic> _object(Object? value, String field) {
    if (value is! Map<String, dynamic>) {
      throw FormatException('$field debe ser un objeto');
    }
    return value;
  }

  static String _string(Object? value, String field) {
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('$field debe ser una cadena no vacía');
    }
    return value;
  }

  static int? _score(Object? value, String field) {
    if (value == null) return null;
    if (value is! int || value < 0) {
      throw FormatException('$field debe ser un entero no negativo o null');
    }
    return value;
  }

  static String? _optionalString(Object? value, String field) {
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('$field debe ser una cadena o null');
    }
    final text = value.trim();
    return text.isEmpty ? null : text;
  }
}
