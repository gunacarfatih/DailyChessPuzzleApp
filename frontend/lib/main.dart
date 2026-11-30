import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/api_constants.dart';
import 'features/splash/screens/splash_page.dart';

import 'providers/auth_provider.dart';
import 'providers/leaderboard_provider.dart';
import 'providers/profile_provider.dart';

void main() {
  if (kReleaseMode && !ApiConstants.baseUrl.startsWith('https://')) {
    throw StateError('Release builds require an HTTPS API_BASE_URL.');
  }

  runApp(const DailyChessPuzzleApp());
}

class DailyChessPuzzleApp extends StatelessWidget {
  const DailyChessPuzzleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),

        ChangeNotifierProvider<LeaderboardProvider>(
          create: (_) => LeaderboardProvider(),
        ),

        ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>(
          lazy: false,
          create: (_) => ProfileProvider(),
          update: (_, auth, previous) {
            final profile = previous!;

            profile.bindSession(
              userId: auth.isLoggedIn ? auth.userId : null,
              sessionGeneration: auth.sessionGeneration,
            );

            return profile;
          },
        ),
      ],

      child: MaterialApp(
        title: 'Checkrix',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const SplashPage(),
      ),
    );
  }
}
