part of '../leaderboard_page.dart';

extension _LeaderboardCountry on LeaderboardPageState {
  String? _countryFor(AuthProvider auth) => auth.isLoggedIn
      ? CountryCatalog.normalize(auth.countryCode)
      : _guestCountryCode;
  Future<void> _initializeCountryPreference() async {
    try {
      final country = await _countryPreferenceStorage.getCountryCode();

      if (!mounted) return;

      _updateState(() {
        _guestCountryCode = country;
      });

      final effectiveCountry = _countryFor(context.read<AuthProvider>());

      if (effectiveCountry != null) {
        await context.read<LeaderboardProvider>().loadLeaderboard(
          country: effectiveCountry,
          period: 'all',
        );
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Ulke tercihi yukleme hatasi: $error');
      }
    }
  }

  Future<void> _selectGuestCountry() async {
    if (!mounted ||
        _countrySelectionInProgress ||
        context.read<AuthProvider>().isLoggedIn) {
      return;
    }

    final generation = context.read<AuthProvider>().sessionGeneration;

    _updateState(() {
      _countrySelectionInProgress = true;
    });

    try {
      final selected = await CountryPicker.show(
        context,
        selectedCountryCode: _guestCountryCode,
      );

      if (!mounted) return;

      final auth = context.read<AuthProvider>();

      if (auth.isLoggedIn || auth.sessionGeneration != generation) {
        return;
      }

      final country = CountryCatalog.normalize(selected);

      if (country == null) return;

      await _countryPreferenceStorage.saveCountryCode(country);

      if (!mounted) return;

      final currentAuth = context.read<AuthProvider>();

      if (currentAuth.isLoggedIn ||
          currentAuth.sessionGeneration != generation) {
        return;
      }

      _updateState(() {
        _guestCountryCode = country;
        _selectedCountry = 'Country';
      });

      await widget.onGuestCountryChanged?.call(country);

      if (!mounted) return;

      await _loadLeaderboard();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Ulke secimi hatasi: $error');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).countryPreferenceUpdateFailed,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        _updateState(() {
          _countrySelectionInProgress = false;
        });
      }
    }
  }
}
