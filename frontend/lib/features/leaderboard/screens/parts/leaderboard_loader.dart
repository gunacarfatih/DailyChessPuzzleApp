part of '../leaderboard_page.dart';

extension _LeaderboardLoader on LeaderboardPageState {
  // Seçili ülkenin leaderboard verisini Provider üzerinden yükler.
  //
  // forceRefresh false:
  // Bellekte veri varsa mevcut veriyi kullanır.
  //
  // forceRefresh true:
  // API üzerinden yeniden veri ister.
  Future<void> _loadLeaderboard({bool forceRefresh = false}) async {
    if (!mounted) return;

    final country = _selectedCountry == 'Global'
        ? null
        : _countryFor(context.read<AuthProvider>());

    await context.read<LeaderboardProvider>().loadLeaderboard(
      country: country,
      period: 'all',
      forceRefresh: forceRefresh,
    );
  }

  // API yanıtından seçili dönemin verisini alır.
  LeaderboardPeriod? _getSelectedLeaderboard(LeaderboardResponse? leaderboard) {
    if (leaderboard == null) return null;

    switch (_selectedPeriod) {
      case 'daily':
        return leaderboard.daily;

      case 'weekly':
        return leaderboard.weekly;

      case 'monthly':
        return leaderboard.monthly;

      case 'allTime':
        return leaderboard.allTime;

      default:
        return leaderboard.daily;
    }
  }
}
