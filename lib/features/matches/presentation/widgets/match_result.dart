import '../../domain/entities/match_summary.dart';

String matchResult(MatchSummary match) {
  if (const {'SCHEDULED', 'TIMED'}.contains(match.status)) {
    return 'vs';
  }
  if (match.homeScore != null && match.awayScore != null) {
    return '${match.homeScore} - ${match.awayScore}';
  }
  return switch (match.status) {
    'POSTPONED' => 'Aplazado',
    'CANCELLED' => 'Cancelado',
    'SUSPENDED' => 'Suspendido',
    'AWARDED' => 'Adjudicado',
    _ => 'Marcador no disponible',
  };
}
