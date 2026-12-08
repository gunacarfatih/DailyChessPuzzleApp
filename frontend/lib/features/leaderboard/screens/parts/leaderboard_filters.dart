part of '../leaderboard_page.dart';

extension _LeaderboardFilters on LeaderboardPageState {
  Widget _buildCountrySelector(String? country) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2923),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildCountryButton(
            label: AppLocalizations.of(context).global,
            value: 'Global',
          ),
          if (country != null && country.isNotEmpty)
            _buildCountryButton(
              label:
                  '${CountryCatalog.flagEmoji(country)} '
                  '${CountryNames.nameOf(country, Localizations.localeOf(context).languageCode) ?? country}',
              value: 'Country',
            ),
          if (!context.watch<AuthProvider>().isLoggedIn)
            IconButton(
              tooltip: AppLocalizations.of(context).selectCountry,
              onPressed: _countrySelectionInProgress
                  ? null
                  : _selectGuestCountry,
              icon: const Icon(Icons.expand_more, color: Color(0xFFB7D7A8)),
            ),
        ],
      ),
    );
  }

  Widget _buildCountryButton({required String label, required String value}) {
    final isSelected =
        _selectedCountry == value ||
        (value == 'Global' &&
            _countryFor(context.read<AuthProvider>()) == null);

    return Expanded(
      child: InkWell(
        onTap: () {
          if (_selectedCountry == value &&
              (value != 'Global' ||
                  _countryFor(context.read<AuthProvider>()) != null)) {
            return;
          }

          _updateState(() {
            _selectedCountry = value;
          });

          // Provider daha önce yüklenmiş veriyi varsa kullanır.
          _loadLeaderboard();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF354A39) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Semantics(
            button: true,
            selected: isSelected,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected ? const Color(0xFFB7D7A8) : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodSelector() {
    final periods = [
      {'value': 'daily', 'label': AppLocalizations.of(context).periodDaily},
      {'value': 'weekly', 'label': AppLocalizations.of(context).periodWeekly},
      {'value': 'monthly', 'label': AppLocalizations.of(context).periodMonthly},
      {'value': 'allTime', 'label': AppLocalizations.of(context).periodAllTime},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: periods.map((period) {
          final value = period['value']!;
          final label = period['label']!;
          final isSelected = _selectedPeriod == value;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                if (_selectedPeriod == value) return;

                _updateState(() {
                  _selectedPeriod = value;
                });
                _loadLeaderboard();
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFB7D7A8)
                      : const Color(0xFF1B2923),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isSelected
                          ? const Color(0xFF17251E)
                          : Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
