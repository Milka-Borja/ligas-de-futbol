import 'dart:convert';

import 'package:app_ligas_futbol/core/error/app_exception.dart';
import 'package:app_ligas_futbol/core/network/dio_client.dart';
import 'package:app_ligas_futbol/features/matches/data/datasources/matches_remote_datasource.dart';
import 'package:app_ligas_futbol/features/matches/data/models/match_detail_dto.dart';
import 'package:app_ligas_futbol/features/matches/data/models/match_dto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

class StubAdapter implements HttpClientAdapter {
  StubAdapter(this.handle);
  final Future<ResponseBody> Function(RequestOptions) handle;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handle(options);

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> fixture(DateTime date, {String status = 'TIMED'}) => {
  'id': 123,
  'competition': {'id': 42, 'name': 'Liga'},
  'homeTeam': {'name': 'Local'},
  'awayTeam': {'name': 'Visitante'},
  'utcDate': date.toUtc().toIso8601String(),
  'status': status,
  'score': {
    'fullTime': {'home': null, 'away': null},
  },
};

ResponseBody jsonResponse(Object value, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(value),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.loadFromString(envString: 'FOOTBALL_API_KEY=test-token');
  });

  test('carga dotenv antes de crear el cliente y configura el token', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler('flutter/assets', (message) async {
      if (message == null ||
          utf8.decode(message.buffer.asUint8List()) != '.env') {
        return null;
      }
      return ByteData.sublistView(
        Uint8List.fromList(utf8.encode('FOOTBALL_API_KEY=sample-token')),
      );
    });
    addTearDown(() {
      messenger.setMockMessageHandler('flutter/assets', null);
      dotenv.loadFromString(envString: 'FOOTBALL_API_KEY=test-token');
    });
    await dotenv.load(fileName: '.env');
    final dio = DioClient().dio;
    final requests = <RequestOptions>[];
    dio.httpClientAdapter = StubAdapter((options) async {
      requests.add(options);
      return jsonResponse({});
    });
    await dio.get<dynamic>(
      '/matches',
      options: Options(headers: {'X-Auth-Token': ''}),
    );
    await dio.get<dynamic>('/matches/123');
    await dio.get<dynamic>('https://example.com/other');
    expect(requests[0].headers['X-Auth-Token'], 'sample-token');
    expect(requests[1].headers['X-Auth-Token'], 'sample-token');
    expect(requests[2].headers.containsKey('X-Auth-Token'), isFalse);
  });

  test('DTO valida tipos, estado, hora y marcador sin inventar datos', () {
    final valid = fixture(DateTime.utc(2026, 12, 10));
    expect(MatchDto.fromJson(valid).summary.homeTeam, 'Local');
    final missingScore = Map<String, dynamic>.from(valid)..remove('score');
    expect(MatchDto.fromJson(missingScore).summary.homeScore, isNull);
    for (final invalid in [
      {...valid, 'competition': null},
      {...valid, 'utcDate': '2026-12-10T12:00:00'},
      {...valid, 'status': 'NEW_STATUS'},
      {
        ...valid,
        'score': {
          'fullTime': {'home': 1, 'away': null},
        },
      },
      {
        ...valid,
        'homeTeam': {'name': 123},
      },
    ]) {
      expect(() => MatchDto.fromJson(invalid), throwsFormatException);
    }
  });

  test('mapea imágenes opcionales de lista y detalle', () {
    final json = {
      ...fixture(DateTime.utc(2026, 12, 10)),
      'homeTeam': {'name': 'Local', 'crest': ' https://example.com/home.png '},
      'awayTeam': {
        'name': 'Visitante',
        'crest': 'https://example.com/away.svg',
      },
      'competition': {
        'id': 42,
        'name': 'Liga',
        'emblem': 'https://example.com/league.png',
      },
      'area': {'name': 'España', 'flag': 'https://example.com/flag.png'},
    };
    final summary = MatchDto.fromJson(json).summary;
    final detail = MatchDetailDto.fromJson(json).detail;
    for (final match in [summary, detail.match]) {
      expect(match.homeCrest, 'https://example.com/home.png');
      expect(match.awayCrest, 'https://example.com/away.svg');
      expect(match.competitionEmblem, 'https://example.com/league.png');
      expect(match.countryFlag, 'https://example.com/flag.png');
    }
    final empty = {
      ...json,
      'homeTeam': {'name': 'Local', 'crest': ' '},
      'area': {'name': 'España'},
    };
    expect(MatchDto.fromJson(empty).summary.homeCrest, isNull);
    expect(MatchDto.fromJson(empty).summary.countryFlag, isNull);
    expect(
      () => MatchDto.fromJson({
        ...json,
        'homeTeam': {'name': 'Local', 'crest': 3},
      }),
      throwsFormatException,
    );
  });

  test('detalle valida datos y campos opcionales', () {
    final json = {
      ...fixture(DateTime.utc(2026, 12, 10)),
      'area': {'name': 'España'},
      'matchday': 5,
      'venue': '  Estadio  ',
    };
    final detail = MatchDetailDto.fromJson(json).detail;
    expect(detail.match.id, 123);
    expect(detail.country, 'España');
    expect(detail.matchday, 5);
    expect(detail.venue, 'Estadio');
    final optional = {...json, 'matchday': null, 'venue': '  '};
    final withoutOptional = MatchDetailDto.fromJson(optional).detail;
    expect(withoutOptional.matchday, isNull);
    expect(withoutOptional.venue, isNull);
    for (final invalid in [
      {...json, 'id': null},
      {...json, 'area': null},
      {...json, 'matchday': '5'},
      {...json, 'venue': 2},
    ]) {
      expect(() => MatchDetailDto.fromJson(invalid), throwsFormatException);
    }
  });

  test(
    'consulta detalle por ID y rechaza respuesta inválida con status',
    () async {
      final logs = <String>[];
      final oldPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) =>
          logs.add(message ?? '');
      addTearDown(() => debugPrint = oldPrint);
      final dio = Dio();
      late RequestOptions request;
      dio.httpClientAdapter = StubAdapter((options) async {
        request = options;
        return jsonResponse({
          ...fixture(DateTime.utc(2026, 12, 10)),
          'area': {'name': 'España'},
        });
      });
      final datasource = MatchesRemoteDatasource(dio);
      expect((await datasource.getMatchDetail(123)).detail.country, 'España');
      expect(request.path, '/matches/123');
      await expectLater(
        datasource.getMatchDetail(124),
        throwsA(
          isA<AppException>()
              .having((e) => e.technicalType, 'tipo', 'invalid_response')
              .having((e) => e.statusCode, 'status', 200),
        ),
      );
      expect(logs.join(), contains('type=invalid_response'));
      expect(logs.join(), contains('statusCode=200'));
    },
  );

  test('error HTTP en detalle conserva mensaje y registro técnico', () async {
    final logs = <String>[];
    final oldPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) => logs.add(message ?? '');
    addTearDown(() => debugPrint = oldPrint);
    final dio = DioClient().dio;
    dio.httpClientAdapter = StubAdapter(
      (_) async => jsonResponse({}, status: 429),
    );
    await expectLater(
      MatchesRemoteDatasource(dio).getMatchDetail(123),
      throwsA(isA<AppException>().having((e) => e.statusCode, 'status', 429)),
    );
    expect(logs.join(), contains('type=rate_limit_exceeded'));
    expect(logs.join(), contains('statusCode=429'));
  });

  test('consulta /matches con fechas locales y filtra por día local', () async {
    final dio = Dio();
    final start = DateTime(2026, 12, 10);
    final end = DateTime(2026, 12, 11);
    late RequestOptions request;
    dio.httpClientAdapter = StubAdapter((options) async {
      request = options;
      return jsonResponse({
        'matches': [
          fixture(start.subtract(const Duration(minutes: 1))),
          fixture(start),
          fixture(end.subtract(const Duration(minutes: 1))),
          fixture(end),
        ],
      });
    });
    final matches = await MatchesRemoteDatasource(dio)
        .getMatchesByDate('2026-12-10');
    expect(matches.length, 2);
    expect(request.queryParameters['dateFrom'], '2026-12-09');
    expect(request.queryParameters['dateTo'], '2026-12-11');
    expect(request.path, '/matches');
  });

  test(
    'respuesta vacía válida y respuesta inválida con registro y status',
    () async {
      final logs = <String>[];
      final oldPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) =>
          logs.add(message ?? '');
      addTearDown(() => debugPrint = oldPrint);
      final dio = Dio();
      dio.httpClientAdapter = StubAdapter(
        (_) async => jsonResponse({'matches': []}),
      );
      final datasource = MatchesRemoteDatasource(dio);
      expect(await datasource.getMatchesByDate('2026-12-10'), isEmpty);
      dio.httpClientAdapter = StubAdapter(
        (_) async => jsonResponse({
          'matches': [null],
        }),
      );
      await expectLater(
        datasource.getMatchesByDate('2026-12-10'),
        throwsA(
          isA<AppException>()
              .having((e) => e.technicalType, 'tipo', 'invalid_response')
              .having((e) => e.statusCode, 'status', 200),
        ),
      );
      expect(logs.join(), contains('type=invalid_response'));
      expect(logs.join(), contains('statusCode=200'));
    },
  );

  for (final type in [
    DioExceptionType.connectionError,
    DioExceptionType.connectionTimeout,
  ]) {
    test('error de red $type se registra y se traduce', () async {
      final logs = <String>[];
      final oldPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) =>
          logs.add(message ?? '');
      addTearDown(() => debugPrint = oldPrint);
      final dio = DioClient().dio;
      dio.httpClientAdapter = StubAdapter((options) async {
        throw DioException(requestOptions: options, type: type);
      });
      await expectLater(
        MatchesRemoteDatasource(dio).getMatchesByDate('2026-12-10'),
        throwsA(
          isA<AppException>().having((e) => e.technicalType, 'tipo', type.name),
        ),
      );
      expect(logs.join(), contains('type=${type.name}'));
    });
  }

  test('429 se registra y comunica el límite de consultas', () async {
    final logs = <String>[];
    final oldPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) => logs.add(message ?? '');
    addTearDown(() => debugPrint = oldPrint);
    final dio = DioClient().dio;
    dio.httpClientAdapter = StubAdapter(
      (_) async => jsonResponse({}, status: 429),
    );
    await expectLater(
      MatchesRemoteDatasource(dio).getMatchesByDate('2026-12-10'),
      throwsA(
        isA<AppException>()
            .having((e) => e.statusCode, 'status', 429)
            .having((e) => e.userMessage, 'mensaje', contains('límite')),
      ),
    );
    expect(logs.join(), contains('type=rate_limit_exceeded'));
    expect(logs.join(), contains('statusCode=429'));
  });
}
