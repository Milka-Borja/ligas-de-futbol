import 'package:flutter/material.dart';

import '../../domain/entities/match_summary.dart';
import 'match_date.dart';
import 'match_images.dart';
import 'match_result.dart';

class MatchCard extends StatelessWidget {
  const MatchCard({super.key, required this.match, required this.onTap});

  final MatchSummary match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final result = matchResult(match);
    return Card(
      color: colors.surface,
      elevation: 1,
      shadowColor: colors.primary.withValues(alpha: .10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: _TeamColumn(
                  name: match.homeTeam,
                  crest: match.homeCrest,
                ),
              ),
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: .07),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        result,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.secondary.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        formatMatchTime(match.kickoff),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: _TeamColumn(
                  name: match.awayTeam,
                  crest: match.awayCrest,
                  away: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamColumn extends StatelessWidget {
  const _TeamColumn({
    required this.name,
    required this.crest,
    this.away = false,
  });

  final String name;
  final String? crest;
  final bool away;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: away
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      TeamCrestWidget(url: crest, size: 40),
      const SizedBox(height: 8),
      Text(
        name,
        textAlign: away ? TextAlign.right : TextAlign.left,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    ],
  );
}
