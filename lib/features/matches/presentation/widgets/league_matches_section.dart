import 'package:flutter/material.dart';

import '../../domain/entities/match_summary.dart';
import 'match_card.dart';
import 'match_images.dart';

class LeagueMatchesSection extends StatelessWidget {
  const LeagueMatchesSection({
    super.key,
    required this.matches,
    required this.onMatchTap,
  });

  final List<MatchSummary> matches;
  final ValueChanged<MatchSummary> onMatchTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: CompetitionLogoWidget(
                url: matches.first.competitionEmblem,
                fallbackUrl: matches.first.countryFlag,
                size: 30,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                matches.first.leagueName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary
                    .withValues(alpha: .08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Semantics(
                label:
                    '${matches.length} ${matches.length == 1 ? 'partido' : 'partidos'}',
                excludeSemantics: true,
                child: Text(
                  '${matches.length}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      for (final match in matches)
        MatchCard(match: match, onTap: () => onMatchTap(match)),
    ],
  );
}
