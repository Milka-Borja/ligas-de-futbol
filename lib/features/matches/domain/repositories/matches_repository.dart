import '../entities/match_detail.dart';
import '../entities/match_summary.dart';

abstract class MatchesRepository {
  Future<List<MatchSummary>> getMatchesByDate(String date);
  Future<MatchDetail> getMatchDetail(int matchId);
}
