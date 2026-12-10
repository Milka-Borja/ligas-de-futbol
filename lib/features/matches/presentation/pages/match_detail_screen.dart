import 'package:flutter/material.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/match_detail.dart';
import '../../domain/usecases/get_match_detail.dart';
import '../widgets/match_date.dart';
import '../widgets/match_feedback.dart';
import '../widgets/match_images.dart';
import '../widgets/match_result.dart';

class MatchDetailScreen extends StatefulWidget {
  const MatchDetailScreen({
    super.key,
    required this.matchId,
    required this.getMatchDetail,
  });

  final int matchId;
  final GetMatchDetail getMatchDetail;

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  late Future<MatchDetail> _detail;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  @override
  void didUpdateWidget(covariant MatchDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.matchId != widget.matchId ||
        oldWidget.getMatchDetail != widget.getMatchDetail) {
      _loadDetail();
    }
  }

  void _loadDetail() {
    _detail = widget.getMatchDetail(widget.matchId);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detalle del partido')),
    body: FutureBuilder<MatchDetail>(
      future: _detail,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const MatchLoadingState();
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          if (error is! AppException) {
            ErrorLogger.logTechnicalError(
              technicalType: error.runtimeType.toString(),
              details: 'Error inesperado al cargar el detalle del partido',
              error: error,
            );
          }
          return MatchErrorState(
            message: error is AppException ? error.userMessage : 'No se pudo cargar el detalle del partido. Intenta nuevamente.',
            onRetry: () => setState(_loadDetail),
          );
        }
        final detail = snapshot.requireData;
        final match = detail.match;
        final dateTime = formatMatchDateTime(match.kickoff);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0B3D2E), Color(0xFF14664C)],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CompetitionLogoWidget(
                        url: match.competitionEmblem,
                        fallbackUrl: match.countryFlag,
                        size: 28,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          '${match.leagueName} · ${detail.country}',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 4,
                        child: _DetailTeam(
                          name: match.homeTeam,
                          crest: match.homeCrest,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 16,
                          ),
                          child: Text(
                            matchResult(match),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: _DetailTeam(
                          name: match.awayTeam,
                          crest: match.awayCrest,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      dateTime,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Información del encuentro',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    _InfoRow(icon: Icons.calendar_today, text: dateTime),
                    if (detail.venue != null &&
                        detail.venue!.trim().isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _InfoRow(
                        icon: Icons.stadium_outlined,
                        text: 'Estadio: ${detail.venue}',
                      ),
                    ],
                    if (detail.matchday != null) ...[
                      const SizedBox(height: 14),
                      _InfoRow(
                        icon: Icons.format_list_numbered,
                        text: 'Jornada ${detail.matchday}',
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _DetailTeam extends StatelessWidget {
  const _DetailTeam({required this.name, required this.crest});

  final String name;
  final String? crest;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TeamCrestWidget(url: crest, size: 64, color: Colors.white),
      const SizedBox(height: 12),
      Text(
        name,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20, color: Theme.of(context).colorScheme.secondary),
      const SizedBox(width: 12),
      Expanded(child: Text(text)),
    ],
  );
}
