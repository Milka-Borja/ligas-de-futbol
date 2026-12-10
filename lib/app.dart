import 'package:flutter/material.dart';

import 'features/matches/domain/usecases/get_match_detail.dart';
import 'features/matches/domain/usecases/get_matches_by_date.dart';
import 'features/matches/presentation/pages/home_screen.dart';

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.getMatchesByDate,
    required this.getMatchDetail,
  });

  final GetMatchesByDate getMatchesByDate;
  final GetMatchDetail getMatchDetail;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0B3D2E),
      primary: const Color(0xFF0B3D2E),
      secondary: const Color(0xFF168A65),
      surface: const Color(0xFFF7F9F6),
    );
    return MaterialApp(
      title: 'Ligas de fútbol',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF1F5F1),
        appBarTheme: AppBarTheme(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          centerTitle: false,
        ),
      ),
      home: HomeScreen(
        getMatchesByDate: getMatchesByDate,
        getMatchDetail: getMatchDetail,
      ),
    );
  }
}
