import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../providers/battle_provider.dart';
import '../widgets/battle_match_view.dart';
import 'battle_dashboard_page.dart';
import 'battle_invitations_page.dart';

class BattlePage extends StatelessWidget {
  const BattlePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn || auth.userId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).battleTitle)),
        body: const Center(child: Text('Battle için giriş yapmalısınız.')),
      );
    }

    return ChangeNotifierProvider(
      key: ValueKey(auth.sessionGeneration),
      create: (_) =>
          BattleProvider(ownerKey: 'user_${auth.userId}')..initialize(),
      child: const _BattleView(),
    );
  }
}

class _BattleView extends StatefulWidget {
  const _BattleView();

  @override
  State<_BattleView> createState() => _BattleViewState();
}

class _BattleViewState extends State<_BattleView> with WidgetsBindingObserver {
  late final BattleProvider _provider;

  int _duration = 180;

  @override
  void initState() {
    super.initState();
    _provider = context.read<BattleProvider>();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(_provider.setForeground(state == AppLifecycleState.resumed));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BattleProvider>();

    return PopScope(
      canPop:
          !provider.isActive &&
          !provider.isWaiting &&
          !provider.isQueued &&
          !provider.isBusy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context).battleTitle),
          actions: [
            IconButton(
              tooltip: AppLocalizations.of(context).battleInvitations,
              icon: const Icon(Icons.mail_outline),
              onPressed:
                  provider.isBusy ||
                      provider.isActive ||
                      provider.isWaiting ||
                      provider.isQueued
                  ? null
                  : () async {
                      await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => const BattleInvitationsPage(),
                        ),
                      );

                      if (context.mounted) {
                        await provider.refresh();
                      }
                    },
            ),
            IconButton(
              tooltip: AppLocalizations.of(context).battleStatistics,
              icon: const Icon(Icons.bar_chart),
              onPressed:
                  provider.isBusy ||
                      provider.isActive ||
                      provider.isWaiting ||
                      provider.isQueued
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const BattleDashboardPage(),
                      ),
                    ),
            ),
            IconButton(
              tooltip: 'Yenile',
              onPressed:
                  provider.isBusy || provider.isActive || provider.isWaiting
                  ? null
                  : () => provider.refresh(),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: provider.isActive || provider.isWaiting
              ? _activeMatchLayout(provider)
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        SizedBox(
                          height: 4,
                          child:
                              provider.isBusy &&
                                  !provider.isActive &&
                                  !provider.isWaiting
                              ? const LinearProgressIndicator()
                              : const SizedBox.shrink(),
                        ),

                        if (provider.error != null &&
                            !provider.isActive &&
                            !provider.isWaiting)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                provider.errorCode ?? 'İşlem tamamlanamadı.',
                              ),
                            ),
                          ),

                        if ((provider.hasPendingAction ||
                                provider.recoveryBlocked) &&
                            !provider.isActive &&
                            !provider.isWaiting)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  const Text('Karşılaşma durumu doğrulanıyor.'),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                    onPressed: provider.isBusy
                                        ? null
                                        : () {
                                            if (provider.hasPendingAction) {
                                              provider.retryPendingAction();
                                            } else {
                                              provider.refresh();
                                            }
                                          },
                                    child: const Text('Tekrar dene'),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        if (!provider.isInitialized)
                          FilledButton(
                            onPressed: provider.isBusy
                                ? null
                                : () => provider.initialize(),
                            child: const Text('Bağlan'),
                          )
                        else if (provider.isActive || provider.isWaiting)
                          const BattleMatchView()
                        else if (provider.isQueued)
                          _queueView(provider)
                        else ...[
                          if (provider.isCompleted) const BattleMatchView(),
                          _startView(provider),
                        ],
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  // W16_D8_1_2_STABLE_MATCH
  Widget _activeMatchLayout(BattleProvider provider) {
    final theme = Theme.of(context);
    final needsRecovery =
        !provider.isBusy &&
        (provider.hasPendingAction || provider.recoveryBlocked);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const SingleChildScrollView(
              padding: EdgeInsets.all(12),
              physics: ClampingScrollPhysics(),
              child: BattleMatchView(),
            ),

            if (needsRecovery || provider.error != null)
              Positioned(
                left: 12,
                right: 12,
                top: 8,
                child: Material(
                  elevation: 6,
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.sync_problem_rounded,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            needsRecovery
                                ? 'Karşılaşma durumu doğrulanıyor.'
                                : provider.errorCode ?? 'İşlem tamamlanamadı.',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (needsRecovery)
                          TextButton(
                            onPressed: provider.isBusy
                                ? null
                                : () {
                                    if (provider.hasPendingAction) {
                                      provider.retryPendingAction();
                                    } else {
                                      provider.refresh();
                                    }
                                  },
                            child: const Text('Tekrar dene'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _queueView(BattleProvider provider) {
    return Column(
      children: [
        const SizedBox(height: 40),
        const CircularProgressIndicator(),
        const SizedBox(height: 24),
        const Text('Rakip aranıyor...'),
        const SizedBox(height: 8),
        Text('${provider.ticket?.durationSeconds ?? 0} saniye'),
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: provider.isBusy ? null : () => provider.cancelQueue(),
          child: const Text('Aramayı iptal et'),
        ),
      ],
    );
  }

  // W16_D5_3_START
  Widget _startView(BattleProvider provider) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.primaryContainer, colors.surfaceContainerHighest],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            children: [
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primary.withAlpha(24),
                ),
                child: Icon(
                  Icons.emoji_events_outlined,
                  size: 48,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                AppLocalizations.of(context).battleChallenge,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                AppLocalizations.of(context).battleChallengeDescription,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        Row(
          children: [
            Expanded(
              child: _durationCard(
                seconds: 180,
                label: AppLocalizations.of(context).battleThreeMinutes,
                icon: Icons.bolt_rounded,
                enabled: provider.canEnqueue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _durationCard(
                seconds: 300,
                label: AppLocalizations.of(context).battleFiveMinutes,
                icon: Icons.timer_outlined,
                enabled: provider.canEnqueue,
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        SizedBox(
          height: 56,
          child: FilledButton.icon(
            onPressed: provider.canEnqueue
                ? () => provider.enqueue(_duration)
                : null,
            icon: const Icon(Icons.search),
            label: Text(
              AppLocalizations.of(context).battleFindOpponent,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),

        const SizedBox(height: 16),

        OutlinedButton.icon(
          onPressed: provider.canEnqueue
              ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const BattleDashboardPage(),
                  ),
                )
              : null,
          icon: const Icon(Icons.bar_chart_rounded),
          label: Text(AppLocalizations.of(context).battleStatistics),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
        ),

        const SizedBox(height: 10),

        OutlinedButton.icon(
          onPressed: provider.canEnqueue
              ? () async {
                  await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => const BattleInvitationsPage(),
                    ),
                  );

                  if (context.mounted) {
                    await provider.refresh();
                  }
                }
              : null,
          icon: const Icon(Icons.mail_outline),
          label: Text(AppLocalizations.of(context).battleInvitations),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
        ),
      ],
    );
  }

  Widget _durationCard({
    required int seconds,
    required String label,
    required IconData icon,
    required bool enabled,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = _duration == seconds;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? () => setState(() => _duration = seconds) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 32,
                  color: selected
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                ),
                const SizedBox(height: 10),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: selected ? colors.primary : colors.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  // W16_D5_3_END
}
