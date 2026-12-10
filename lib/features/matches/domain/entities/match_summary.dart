class MatchSummary {
  const MatchSummary({
    required this.id,
    required this.leagueId,
    required this.leagueName,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoff,
    required this.status,
    required this.homeScore,
    required this.awayScore,
    this.homeCrest,
    this.awayCrest,
    this.competitionEmblem,
    this.countryFlag,
  });

  final int id;
  final int leagueId;
  final String leagueName;
  final String homeTeam;
  final String awayTeam;
  final DateTime kickoff;
  final String status;
  final int? homeScore;
  final int? awayScore;
  final String? homeCrest;
  final String? awayCrest;
  final String? competitionEmblem;
  final String? countryFlag;
}
