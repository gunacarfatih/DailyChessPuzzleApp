import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/api_constants.dart';
import 'core/services/leaderboard_signalr_service.dart';
import 'features/splash/screens/splash_page.dart';
import 'features/practice/screens/offline_practice_page.dart';

import 'l10n/generated/app_localizations.dart';

import 'providers/auth_provider.dart';
import 'features/messaging/providers/messaging_provider.dart';
import 'providers/leaderboard_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/locale_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();

  if (kReleaseMode && !ApiConstants.baseUrl.startsWith('https://')) {
    throw StateError('Release builds require an HTTPS API_BASE_URL.');
  }

  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'licenses/UNICODE-CLDR-LICENSE.txt',
    );

    yield LicenseEntryWithLineBreaks(['Unicode CLDR'], license);
  });

  final localeProvider = LocaleProvider();

  await localeProvider.initialize();

  runApp(
    ChangeNotifierProvider<LocaleProvider>.value(
      value: localeProvider,
      child: const DailyChessPuzzleApp(),
    ),
  );
}

class DailyChessPuzzleApp extends StatefulWidget {
  const DailyChessPuzzleApp({super.key, this.signalRServiceFactory});

  final LeaderboardSignalRService Function()? signalRServiceFactory;

  @override
  State<DailyChessPuzzleApp> createState() => _DailyChessPuzzleAppState();
}

class _DailyChessPuzzleAppState extends State<DailyChessPuzzleApp> {
  MessagingProvider? _messaging;
  int? _messagingGeneration;
  int? _messagingUserId;

  MessagingProvider? _messagingFor(AuthProvider auth) {
    final userId = auth.isLoggedIn ? auth.userId : null;
    final generation = auth.sessionGeneration;

    if (_messagingGeneration == generation && _messagingUserId == userId) {
      return _messaging;
    }

    final previous = _messaging;

    _messagingGeneration = generation;
    _messagingUserId = userId;

    _messaging = userId == null
        ? null
        : (MessagingProvider(ownerKey: 'user_$userId')..initialize());

    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        previous.dispose();
      });
    }

    return _messaging;
  }

  @override
  void dispose() {
    _messaging?.dispose();
    super.dispose();
  }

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

      child: Consumer<LocaleProvider>(
        builder: (context, localeProvider, child) {
          final auth = context.watch<AuthProvider>();

          return ChangeNotifierProvider<MessagingProvider?>.value(
            value: _messagingFor(auth),
            child: MaterialApp(
              title: 'Checkrix',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.darkTheme,

              locale: localeProvider.locale,

              supportedLocales: AppLocalizations.supportedLocales,

              localizationsDelegates: AppLocalizations.localizationsDelegates,

              localeListResolutionCallback: LocaleProvider.resolveLocale,

              routes: {
                if (!kIsWeb)
                  '/offline-practice': (_) => const OfflinePracticePage(),
              },
              home: Builder(
                builder: (context) => Stack(
                  children: [
                    SplashPage(
                      signalRServiceFactory: widget.signalRServiceFactory,
                    ),
                    if (!kIsWeb)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: SafeArea(
                          child: Center(
                            child: TextButton.icon(
                              onPressed: () =>
                                  Navigator.of(context)
                                      .pushNamed('/offline-practice'),
                              icon: const Icon(Icons.cloud_off),
                              label: Text(offlineLabel(context)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
