import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';
import 'core/network/api_constants.dart';
import 'core/network/dio_client.dart';
import 'features/matches/data/datasources/matches_remote_datasource.dart';
import 'features/matches/data/repositories/matches_repository_impl.dart';
import 'features/matches/domain/usecases/get_match_detail.dart';
import 'features/matches/domain/usecases/get_matches_by_date.dart';

export 'app.dart' show MyApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  if (ApiConstants.apiKey.trim().isEmpty) {
    throw StateError('FOOTBALL_API_KEY no está definida o está vacía en .env.');
  }

  final datasource = MatchesRemoteDatasource(DioClient().dio);
  final repository = MatchesRepositoryImpl(datasource);
  runApp(
    MyApp(
      getMatchesByDate: GetMatchesByDate(repository),
      getMatchDetail: GetMatchDetail(repository),
    ),
  );
}
