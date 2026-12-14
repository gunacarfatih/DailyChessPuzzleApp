import 'dart:async';

import 'package:flutter/material.dart';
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
        appBar: AppBar(title: const Text('Battle')),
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
          title: const Text('Battle'),
          actions: [
            IconButton(
              tooltip: 'Battle davetleri',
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
              tooltip: 'Battle istatistikleri',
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
              onPressed: provider.isBusy ? null : () => provider.refresh(),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (provider.isBusy) const LinearProgressIndicator(),

                  if (provider.error != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          provider.errorCode ?? 'İşlem tamamlanamadı.',
                        ),
                      ),
                    ),

                  if (provider.hasPendingAction || provider.recoveryBlocked)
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

  Widget _startView(BattleProvider provider) {
    return Column(
      children: [
        const SizedBox(height: 24),
        const Icon(Icons.emoji_events_outlined, size: 72),
        const SizedBox(height: 16),
        Text(
          'Rakibine meydan oku',
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        const Text(
          'Süre bitmeden rakibinden daha yüksek puan topla.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 180, label: Text('3 dakika')),
            ButtonSegment(value: 300, label: Text('5 dakika')),
          ],
          selected: {_duration},
          onSelectionChanged: provider.canEnqueue
              ? (values) {
                  setState(() => _duration = values.first);
                }
              : null,
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: provider.canEnqueue
                ? () => provider.enqueue(_duration)
                : null,
            icon: const Icon(Icons.search),
            label: const Text('Rakip bul'),
          ),
        ),
      ],
    );
  }
}
