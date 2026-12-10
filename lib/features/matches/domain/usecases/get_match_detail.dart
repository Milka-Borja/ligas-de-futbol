import '../entities/match_detail.dart';
import '../repositories/matches_repository.dart';

class GetMatchDetail {
  const GetMatchDetail(this.repository);

  final MatchesRepository repository;

  Future<MatchDetail> call(int matchId) => repository.getMatchDetail(matchId);
}
