import '../entities/match_summary.dart';
import '../repositories/matches_repository.dart';

class GetMatchesByDate {
  const GetMatchesByDate(this.repository);

  final MatchesRepository repository;

  Future<List<MatchSummary>> call(String date) =>
      repository.getMatchesByDate(date);
}
