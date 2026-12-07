
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';
import '../../../core/localization/app_formatters.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/country_catalog.dart';
import '../../../core/localization/country_names.dart';
import '../../../core/storage/country_preference_storage.dart';
import '../../../core/widgets/country_picker.dart';
import '../../../providers/leaderboard_provider.dart';
import '../../../providers/auth_provider.dart';
import '../models/leaderboard_entry.dart';
import '../models/leaderboard_period.dart';
import '../models/leaderboard_response.dart';

part 'parts/leaderboard_country.dart';
part 'parts/leaderboard_loader.dart';
part 'parts/leaderboard_header.dart';
part 'parts/leaderboard_filters.dart';
part 'parts/leaderboard_podium.dart';
part 'parts/leaderboard_rankings.dart';
part 'parts/leaderboard_current_user.dart';
part 'parts/leaderboard_states.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key, this.onGuestCountryChanged});

  final Future<void> Function(String countryCode)? onGuestCountryChanged;

  @override
  State<LeaderboardPage> createState() => LeaderboardPageState();
}

class LeaderboardPageState extends State<LeaderboardPage> {
  final CountryPreferenceStorage _countryPreferenceStorage =
      CountryPreferenceStorage();

  bool _countrySelectionInProgress = false;

  // Kullanıcının seçtiği dönem.
  String _selectedPeriod = 'daily';

  // Kullanıcının seçtiği ülke.
  String _selectedCountry = 'Global';

  String? _guestCountryCode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_loadLeaderboard());
      unawaited(_initializeCountryPreference());
    });
  }

  // Navigasyon sırasında mevcut önbelleği kullanır.
  Future<void> refreshLeaderboard() => _loadLeaderboard();

  // Kullanıcıya gösterilecek Username bilgisini düzenler.
  String _displayUsername(String username) {
    if (username.trim().isEmpty) return AppLocalizations.of(context).player;
    return username;
  }

  @override
  Widget build(BuildContext context) {
    // Provider değişikliklerini dinler.
    final leaderboardProvider = context.watch<LeaderboardProvider>();

    // Seçili ülkenin leaderboard anahtarı.
    final auth = context.watch<AuthProvider>();
    final availableCountry = _countryFor(auth);
    final selectedCountryCode = _selectedCountry == 'Global'
        ? null
        : availableCountry;

    // Provider'dan seçili ülkenin verisini alır.
    final leaderboard = leaderboardProvider.leaderboardFor(
      selectedCountryCode,
      period: 'all',
    );

    // Seçili dönemin verisini belirler.
    final selectedLeaderboard = _getSelectedLeaderboard(leaderboard);

    // Yüklenme ve hata durumlarını Provider'dan alır.
    final isLoading = leaderboardProvider.isLoadingFor(
      selectedCountryCode,
      period: 'all',
    );

    final errorFailure = leaderboardProvider.errorFor(
      selectedCountryCode,
      period: 'all',
    );
    final errorMessage = errorFailure == null
        ? null
        : ApiErrorLocalizer.message(AppLocalizations.of(context), errorFailure);

    return Scaffold(
      backgroundColor: const Color(0xFF101B16),
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context).leaderboard,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF17251E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadLeaderboard(forceRefresh: true),
          color: const Color(0xFFB7D7A8),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              _buildCountrySelector(availableCountry),
              const SizedBox(height: 16),
              _buildPeriodSelector(),
              const SizedBox(height: 24),

              if (selectedLeaderboard == null) ...[
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 50),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFB7D7A8),
                      ),
                    ),
                  )
                else if (errorMessage != null)
                  _buildError(errorMessage)
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 50),
                    child: _buildEmpty(),
                  ),
              ] else ...[
                if (isLoading)
                  const LinearProgressIndicator(color: Color(0xFFB7D7A8)),

                if (errorMessage != null)
                  Text(
                    errorMessage,
                    style: const TextStyle(color: Colors.white70),
                  ),

                if (selectedLeaderboard.rankings.isEmpty &&
                    selectedLeaderboard.currentUser == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 50),
                    child: Center(
                      child: Text(
                        AppLocalizations.of(context).noRankingData,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  )
                else ...[
                  if (selectedLeaderboard.rankings.isNotEmpty) ...[
                    _buildPodium(selectedLeaderboard),
                    const SizedBox(height: 24),
                    _buildRankingList(selectedLeaderboard),
                    const SizedBox(height: 16),
                  ],

                  if (selectedLeaderboard.currentUser != null)
                    _buildCurrentUserCard(selectedLeaderboard),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _updateState(VoidCallback callback) => setState(callback);
}
