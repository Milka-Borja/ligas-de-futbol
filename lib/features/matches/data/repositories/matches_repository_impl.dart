import '../../domain/entities/match_detail.dart';
import '../../domain/entities/match_summary.dart';
import '../../domain/repositories/matches_repository.dart';
import '../datasources/matches_remote_datasource.dart';

class MatchesRepositoryImpl implements MatchesRepository {
  const MatchesRepositoryImpl(this.datasource);

  final MatchesRemoteDatasource datasource;

  @override
  Future<List<MatchSummary>> getMatchesByDate(String date) async {
    final matches = await datasource.getMatchesByDate(date);
    return matches.map((match) => match.summary).toList();
  }

  @override
  Future<MatchDetail> getMatchDetail(int matchId) async {
    final detail = await datasource.getMatchDetail(matchId);
    return detail.detail;
  }
}
