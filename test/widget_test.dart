import 'dart:async';

import 'package:app_ligas_futbol/core/error/app_exception.dart';
import 'package:app_ligas_futbol/app.dart';
import 'package:app_ligas_futbol/features/matches/domain/entities/match_detail.dart';
import 'package:app_ligas_futbol/features/matches/domain/entities/match_summary.dart';
import 'package:app_ligas_futbol/features/matches/domain/repositories/matches_repository.dart';
import 'package:app_ligas_futbol/features/matches/domain/usecases/get_match_detail.dart';
import 'package:app_ligas_futbol/features/matches/domain/usecases/get_matches_by_date.dart';
import 'package:app_ligas_futbol/features/matches/presentation/pages/home_screen.dart';
import 'package:app_ligas_futbol/features/matches/presentation/pages/match_detail_screen.dart';
import 'package:app_ligas_futbol/features/matches/presentation/widgets/match_card.dart';
import 'package:app_ligas_futbol/features/matches/presentation/widgets/match_date.dart';
import 'package:app_ligas_futbol/features/matches/presentation/widgets/match_images.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRepository implements MatchesRepository {
  FakeRepository(this.future, {this.detailFuture, this.onDate, this.onDetail});
  final Future<List<MatchSummary>> future;
  final Future<MatchDetail>? detailFuture;
  final Future<List<MatchSummary>> Function(String)? onDate;
  final Future<MatchDetail> Function(int)? onDetail;
  String? requestedDate;
  int calls = 0;
  int? requestedId;
  int detailCalls = 0;

  @override
  Future<List<MatchSummary>> getMatchesByDate(String date) {
    calls++;
    requestedDate = date;
    return onDate?.call(date) ?? future;
  }

  @override
  Future<MatchDetail> getMatchDetail(int matchId) {
    requestedId = matchId;
    detailCalls++;
    return onDetail?.call(matchId) ?? detailFuture!;
  }
}

MatchSummary match({
  required int leagueId,
  required String league,
  required String home,
  required String away,
  required String status,
  int? homeScore,
  int? awayScore,
}) => MatchSummary(
  id: 123,
  leagueId: leagueId,
  leagueName: league,
  homeTeam: home,
  awayTeam: away,
  kickoff: DateTime.utc(2026, 12, 10, 23, 45),
  status: status,
  homeScore: homeScore,
  awayScore: awayScore,
);

void main() {
  testWidgets('carga una vez y agrupa partidos, marcadores y hora local', (
    tester,
  ) async {
    final completer = Completer<List<MatchSummary>>();
    final repo = FakeRepository(completer.future);
    final screen = MaterialApp(
      home: HomeScreen(
        getMatchesByDate: GetMatchesByDate(repo),
        getMatchDetail: GetMatchDetail(repo),
      ),
    );
    final before = DateTime.now();
    await tester.pumpWidget(screen);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final today = DateTime.now();
    String date(DateTime value) =>
        '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
    expect([date(before), date(today)], contains(repo.requestedDate));
    completer.complete([
      match(
        leagueId: 1,
        league: 'Liga A',
        home: 'Uno',
        away: 'Dos',
        status: 'TIMED',
      ),
      match(
        leagueId: 2,
        league: 'Liga B',
        home: 'Tres',
        away: 'Cuatro',
        status: 'FINISHED',
        homeScore: 2,
        awayScore: 1,
      ),
      match(
        leagueId: 1,
        league: 'Liga A',
        home: 'Cinco',
        away: 'Seis',
        status: 'IN_PLAY',
        homeScore: 0,
        awayScore: 0,
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Liga A'), findsOneWidget);
    expect(find.text('Liga B'), findsOneWidget);
    expect(find.text('Uno'), findsOneWidget);
    expect(find.text('Dos'), findsOneWidget);
    expect(find.text('vs'), findsOneWidget);
    expect(find.text('2 - 1'), findsOneWidget);
    expect(find.text('0 - 0'), findsOneWidget);
    final local = DateTime.utc(2026, 12, 10, 23, 45).toLocal();
    final time =
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
    expect(find.text(time), findsNWidgets(3));
    await tester.pumpWidget(screen);
    expect(repo.calls, 1);
  });

  testWidgets('muestra estado vacío', (tester) async {
    final repo = FakeRepository(Future.value([]));
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          getMatchesByDate: GetMatchesByDate(repo),
          getMatchDetail: GetMatchDetail(repo),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No hay partidos programados para esa fecha'),
      findsOneWidget,
    );
    expect(find.byType(Center), findsWidgets);
  });

  testWidgets('muestra el mensaje comprensible de error', (tester) async {
    final completer = Completer<List<MatchSummary>>();
    final repo = FakeRepository(completer.future);
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          getMatchesByDate: GetMatchesByDate(repo),
          getMatchDetail: GetMatchDetail(repo),
        ),
      ),
    );
    completer.completeError(
      const AppException(
        userMessage: 'Límite de consultas alcanzado.',
        technicalType: 'rate_limit_exceeded',
        statusCode: 429,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Límite de consultas alcanzado.'), findsOneWidget);
  });

  testWidgets(
    'selector conserva estado al cancelar o confirmar la misma fecha',
    (tester) async {
      final game = match(
        leagueId: 1,
        league: 'Liga',
        home: 'Uno',
        away: 'Dos',
        status: 'TIMED',
      );
      final selectedDateResult = Completer<List<MatchSummary>>();
      final repo = FakeRepository(
        Future.value([game]),
        onDate: (date) {
          final today = DateTime.now();
          final todayText =
              '${today.year.toString().padLeft(4, '0')}-'
              '${today.month.toString().padLeft(2, '0')}-'
              '${today.day.toString().padLeft(2, '0')}';
          return date == todayText
              ? Future.value([game])
              : selectedDateResult.future;
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            getMatchesByDate: GetMatchesByDate(repo),
            getMatchDetail: GetMatchDetail(repo),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final now = DateTime.now();
      final today = DateUtils.dateOnly(now);
      final target = today.day == 1
          ? today.add(const Duration(days: 1))
          : today.subtract(const Duration(days: 1));

      await tester.tap(find.byTooltip('Seleccionar fecha'));
      await tester.pumpAndSettle();
      var picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(DateUtils.isSameDay(picker.initialDate, today), isTrue);
      expect(
        DateUtils.isSameDay(
          picker.firstDate,
          now.subtract(const Duration(days: 30)),
        ),
        isTrue,
      );
      expect(
        DateUtils.isSameDay(picker.lastDate, now.add(const Duration(days: 30))),
        isTrue,
      );
      await tester.tap(
        find.text(
          MaterialLocalizations.of(
            tester.element(find.byType(DatePickerDialog)),
          ).cancelButtonLabel,
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.calls, 1);
      expect(find.text('Uno'), findsOneWidget);

      await tester.tap(find.byTooltip('Seleccionar fecha'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(repo.calls, 1);
      expect(find.text('Uno'), findsOneWidget);

      await tester.tap(find.byTooltip('Seleccionar fecha'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CalendarDatePicker),
          matching: find.text('${target.day}'),
        ),
      );
      await tester.tap(find.text('OK'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      selectedDateResult.complete([]);
      await tester.pumpAndSettle();
      final date =
          '${target.year.toString().padLeft(4, '0')}-'
          '${target.month.toString().padLeft(2, '0')}-'
          '${target.day.toString().padLeft(2, '0')}';
      expect(repo.calls, 2);
      expect(repo.requestedDate, date);
      expect(
        find.text('No hay partidos programados en esta fecha'),
        findsOneWidget,
      );
      expect(find.text(formatSelectedDate(target)), findsOneWidget);

      await tester.tap(find.byTooltip('Seleccionar fecha'));
      await tester.pumpAndSettle();
      picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
      expect(DateUtils.isSameDay(picker.initialDate, target), isTrue);
      await tester.tap(
        find.text(
          MaterialLocalizations.of(
            tester.element(find.byType(DatePickerDialog)),
          ).cancelButtonLabel,
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.calls, 2);
      expect(
        find.text('No hay partidos programados en esta fecha'),
        findsOneWidget,
      );
    },
  );

  testWidgets('detalle carga por ID y volver conserva fecha y lista', (
    tester,
  ) async {
    final game = match(
      leagueId: 1,
      league: 'Liga',
      home: 'Uno',
      away: 'Dos',
      status: 'FINISHED',
      homeScore: 2,
      awayScore: 1,
    );
    final completer = Completer<MatchDetail>();
    final repo = FakeRepository(
      Future.value([game]),
      detailFuture: completer.future,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          getMatchesByDate: GetMatchesByDate(repo),
          getMatchDetail: GetMatchDetail(repo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final today = DateUtils.dateOnly(DateTime.now());
    final target = today.day == 1
        ? today.add(const Duration(days: 1))
        : today.subtract(const Duration(days: 1));
    await tester.tap(find.byTooltip('Seleccionar fecha'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CalendarDatePicker),
        matching: find.text('${target.day}'),
      ),
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final selectedDate = repo.requestedDate;
    await tester.tap(
      find.ancestor(of: find.text('Uno'), matching: find.byType(MatchCard)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(repo.requestedId, 123);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    completer.complete(
      MatchDetail(
        match: game,
        country: 'España',
        matchday: 7,
        venue: 'Estadio',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Uno'), findsOneWidget);
    expect(find.text('Dos'), findsOneWidget);
    expect(find.text('2 - 1'), findsOneWidget);
    expect(find.text('Liga · España'), findsOneWidget);
    expect(find.text('Jornada 7'), findsOneWidget);
    expect(find.text('Estadio: Estadio'), findsOneWidget);
    final local = game.kickoff.toLocal();
    final dateTime =
        '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
    expect(find.text(dateTime), findsNWidgets(2));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(repo.requestedDate, selectedDate);
    expect(find.text(formatSelectedDate(target)), findsOneWidget);
    expect(find.text('Uno'), findsOneWidget);
    await tester.tap(
      find.ancestor(of: find.text('Uno'), matching: find.byType(MatchCard)),
    );
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.text(formatSelectedDate(target)), findsOneWidget);
    expect(find.text('Uno'), findsOneWidget);
  });

  testWidgets('detalle omite campos opcionales y muestra vs', (tester) async {
    final game = match(
      leagueId: 1,
      league: 'Liga',
      home: 'Uno',
      away: 'Dos',
      status: 'TIMED',
    );
    final repo = FakeRepository(
      Future.value([]),
      detailFuture: Future.value(
        MatchDetail(match: game, country: 'España', venue: '  '),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MatchDetailScreen(
          matchId: 123,
          getMatchDetail: GetMatchDetail(repo),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Uno'), findsOneWidget);
    expect(find.text('Dos'), findsOneWidget);
    expect(find.text('vs'), findsOneWidget);
    expect(find.textContaining('Jornada'), findsNothing);
    expect(find.textContaining('Estadio:'), findsNothing);
  });

  testWidgets('detalle muestra errores comprensibles', (tester) async {
    final completer = Completer<MatchDetail>();
    final repo = FakeRepository(
      Future.value([]),
      detailFuture: completer.future,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MatchDetailScreen(
          matchId: 123,
          getMatchDetail: GetMatchDetail(repo),
        ),
      ),
    );
    completer.completeError(
      const AppException(
        userMessage: 'No hay conexión.',
        technicalType: 'connectionError',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No hay conexión.'), findsOneWidget);
  });

  testWidgets('detalle registra errores inesperados', (tester) async {
    final logs = <String>[];
    final previous = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) => logs.add(message ?? '');
    addTearDown(() => debugPrint = previous);
    final completer = Completer<MatchDetail>();
    final repo = FakeRepository(
      Future.value([]),
      detailFuture: completer.future,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MatchDetailScreen(
          matchId: 123,
          getMatchDetail: GetMatchDetail(repo),
        ),
      ),
    );
    completer.completeError(StateError('detalle inválido'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'No se pudo cargar el detalle del partido. Intenta nuevamente.',
      ),
      findsOneWidget,
    );
    expect(logs.join(), contains('type=StateError'));
    debugPrint = previous;
  });

  testWidgets('escudos muestran iconos para ausencia, SVG y fallos de red', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            TeamCrestWidget(url: null),
            TeamCrestWidget(url: 'https://example.com/crest.SVG?size=2'),
            CompetitionLogoWidget(url: ''),
            CompetitionLogoWidget(
              url: 'https://example.com/emblem.svg',
              fallbackUrl: 'https://example.com/flag.png',
            ),
          ],
        ),
      ),
    );
    expect(find.byIcon(Icons.shield_outlined), findsNWidgets(2));
    expect(find.byIcon(Icons.emoji_events_outlined), findsWidgets);
    final networkImage =
        tester.widget<Image>(find.byType(Image)).image as NetworkImage;
    expect(networkImage.url, 'https://example.com/flag.png');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.emoji_events_outlined), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reintentar actualiza la lista sin cambiar la fecha', (
    tester,
  ) async {
    final failed = Completer<List<MatchSummary>>();
    final game = match(
      leagueId: 1,
      league: 'Liga',
      home: 'Uno',
      away: 'Dos',
      status: 'TIMED',
    );
    late final FakeRepository repo;
    repo = FakeRepository(
      failed.future,
      onDate: (_) => repo.calls == 1 ? failed.future : Future.value([game]),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          getMatchesByDate: GetMatchesByDate(repo),
          getMatchDetail: GetMatchDetail(repo),
        ),
      ),
    );
    final date = repo.requestedDate;
    failed.completeError(
      const AppException(
        userMessage: 'No hay conexión.',
        technicalType: 'connectionError',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No hay conexión.'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(repo.requestedDate, date);
    expect(find.text('Uno'), findsOneWidget);
  });

  testWidgets('reintentar vuelve a consultar el detalle del mismo partido', (
    tester,
  ) async {
    final failed = Completer<MatchDetail>();
    final game = match(
      leagueId: 1,
      league: 'Liga',
      home: 'Uno',
      away: 'Dos',
      status: 'TIMED',
    );
    late final FakeRepository repo;
    repo = FakeRepository(
      Future.value([]),
      onDetail: (_) => repo.detailCalls == 1
          ? failed.future
          : Future.value(MatchDetail(match: game, country: 'España')),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MatchDetailScreen(
          matchId: 123,
          getMatchDetail: GetMatchDetail(repo),
        ),
      ),
    );
    failed.completeError(
      const AppException(
        userMessage: 'No hay conexión.',
        technicalType: 'connectionError',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(repo.detailCalls, 2);
    expect(repo.requestedId, 123);
    expect(find.text('Uno'), findsOneWidget);
  });

  testWidgets('tarjeta se adapta a nombres largos y texto grande', (
    tester,
  ) async {
    final game = match(
      leagueId: 1,
      league: 'Liga',
      home: 'Equipo local con nombre muy largo',
      away: 'Equipo visitante con nombre muy largo',
      status: 'FINISHED',
      homeScore: 2,
      awayScore: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.6),
          ),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: MatchCard(match: game, onTap: () {}),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('pantallas se adaptan a móvil y texto ampliado', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final game = match(
      leagueId: 1,
      league: 'Liga con un nombre especialmente largo',
      home: 'Equipo local con un nombre especialmente largo',
      away: 'Equipo visitante con un nombre especialmente largo',
      status: 'FINISHED',
      homeScore: 2,
      awayScore: 1,
    );
    final repo = FakeRepository(
      Future.value([game]),
      detailFuture: Future.value(MatchDetail(match: game, country: 'España')),
    );
    await tester.pumpWidget(
      MyApp(
        getMatchesByDate: GetMatchesByDate(repo),
        getMatchDetail: GetMatchDetail(repo),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(tester.getRect(find.byType(MatchCard)).top, lessThan(640));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byType(MatchCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MatchCard));
    await tester.pumpAndSettle();
    expect(find.byType(MatchDetailScreen), findsOneWidget);
    expect(find.text('2 - 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
