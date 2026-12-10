import 'match_summary.dart';

class MatchDetail {
  const MatchDetail({
    required this.match,
    required this.country,
    this.matchday,
    this.venue,
  });

  final MatchSummary match;
  final String country;
  final int? matchday;
  final String? venue;
}
