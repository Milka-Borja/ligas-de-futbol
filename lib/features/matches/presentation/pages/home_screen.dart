import 'package:flutter/material.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/match_summary.dart';
import '../../domain/usecases/get_match_detail.dart';
import '../../domain/usecases/get_matches_by_date.dart';
import '../widgets/empty_matches_state.dart';
import '../widgets/league_matches_section.dart';
import '../widgets/match_date.dart';
import '../widgets/match_feedback.dart';
import 'match_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.getMatchesByDate,
    required this.getMatchDetail,
  });

  final GetMatchesByDate getMatchesByDate;
  final GetMatchDetail getMatchDetail;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<MatchSummary>> _matches;
  late DateTime _selectedDate;
  bool _filtered = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateUtils.dateOnly(DateTime.now());
    _loadMatches();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.getMatchesByDate != widget.getMatchesByDate) {
      _loadMatches();
    }
  }

  void _loadMatches() {
    final date =
        '${_selectedDate.year.toString().padLeft(4, '0')}-'
        '${_selectedDate.month.toString().padLeft(2, '0')}-'
        '${_selectedDate.day.toString().padLeft(2, '0')}';
    _matches = widget.getMatchesByDate(date);
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final firstDate = now.subtract(const Duration(days: 30));
    final lastDate = now.add(const Duration(days: 30));
    final firstDay = DateUtils.dateOnly(firstDate);
    final lastDay = DateUtils.dateOnly(lastDate);
    final initialDate = _selectedDate.isBefore(firstDay)
        ? firstDay
        : _selectedDate.isAfter(lastDay)
        ? lastDay
        : _selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (!mounted ||
        picked == null ||
        DateUtils.isSameDay(picked, _selectedDate)) {
      return;
    }
    setState(() {
      _selectedDate = DateUtils.dateOnly(picked);
      _filtered = true;
      _loadMatches();
    });
  }

  void _openDetail(MatchSummary match) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => MatchDetailScreen(
          matchId: match.id,
          getMatchDetail: widget.getMatchDetail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Fútbol')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CALENDARIO DE PARTIDOS',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.onPrimary.withValues(alpha: .75),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        formatSelectedDate(_selectedDate),
                        key: const ValueKey('selected-date'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Seleccionar fecha',
                  onPressed: _selectDate,
                  icon: const Icon(Icons.calendar_month_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<MatchSummary>>(
              future: _matches,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const MatchLoadingState();
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  if (error is! AppException) {
                    ErrorLogger.logTechnicalError(
                      technicalType: error.runtimeType.toString(),
                      details: 'Error inesperado al cargar partidos',
                      error: error,
                    );
                  }
                  return MatchErrorState(
                    message: error is AppException ? error.userMessage : 'No se pudieron cargar los partidos. Intenta nuevamente.',
                    onRetry: () => setState(_loadMatches),
                  );
                }
                final matches = snapshot.requireData;
                if (matches.isEmpty) {
                  return EmptyMatchesState(filtered: _filtered);
                }

                final groups = <int, List<MatchSummary>>{};
                for (final match in matches) {
                  groups.putIfAbsent(match.leagueId, () => []).add(match);
                }
                return ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    for (final group in groups.values)
                      LeagueMatchesSection(
                        matches: group,
                        onMatchTap: _openDetail,
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
