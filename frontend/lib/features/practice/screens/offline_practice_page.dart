import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../models/offline_practice_pack.dart';
import '../../../shared/widgets/game_puzzle_board.dart';
import '../models/practice_enums.dart';
import '../providers/offline_practice_provider.dart';

String offlineLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'tr' => 'Çevrimdışı antrenman',
      'de' => 'Offline-Training',
      'fr' => 'Entraînement hors ligne',
      'es' => 'Entrenamiento sin conexión',
      _ => 'Offline practice',
    };
String packLabel(BuildContext context) => _packText(context, 'download');

const _packStrings = <String, List<String>>{
  'catalog': [
    'Paketler',
    'Puzzle packs',
    'Aufgabenpakete',
    'Packs d’exercices',
    'Paquetes de ejercicios',
  ],
  'refresh': [
    'Kataloğu yenile',
    'Refresh catalog',
    'Katalog aktualisieren',
    'Actualiser le catalogue',
    'Actualizar catálogo',
  ],
  'download': [
    'İndir',
    'Download',
    'Herunterladen',
    'Télécharger',
    'Descargar',
  ],
  'update': [
    'Güncelle',
    'Update',
    'Aktualisieren',
    'Mettre à jour',
    'Actualizar',
  ],
  'delete': ['Sil', 'Delete', 'Löschen', 'Supprimer', 'Eliminar'],
  'installed': ['Yüklü', 'Installed', 'Installiert', 'Installé', 'Instalado'],
  'available': [
    'İndirilebilir',
    'Available',
    'Verfügbar',
    'Disponible',
    'Disponible',
  ],
  'empty': [
    'Başlamak için bir paket indirin.',
    'Download a pack to get started.',
    'Lade ein Paket herunter, um zu beginnen.',
    'Téléchargez un pack pour commencer.',
    'Descarga un paquete para empezar.',
  ],
  'unavailable': [
    'Kataloğa ulaşılamadı. Yüklü paketler çevrimdışı kullanılabilir.',
    'Catalog unavailable. Installed packs work offline.',
    'Katalog nicht erreichbar. Installierte Pakete funktionieren offline.',
    'Catalogue indisponible. Les packs installés fonctionnent hors ligne.',
    'Catálogo no disponible. Los paquetes instalados funcionan sin conexión.',
  ],
  'noCatalog': [
    'Kataloğu görüntülemek için yenileyin.',
    'Refresh to view available packs.',
    'Aktualisiere den Katalog, um Pakete anzuzeigen.',
    'Actualisez le catalogue pour voir les packs.',
    'Actualiza el catálogo para ver los paquetes.',
  ],
  'noAvailable': [
    'İndirilebilir paket yok.',
    'No packs available.',
    'Keine Pakete verfügbar.',
    'Aucun pack disponible.',
    'No hay paquetes disponibles.',
  ],
  'confirm': [
    'Paket kaldırılsın mı? Çözüm geçmişiniz korunur.',
    'Remove this pack? Your practice history is kept.',
    'Paket löschen? Dein Trainingsverlauf bleibt erhalten.',
    'Supprimer ce pack ? Votre historique sera conservé.',
    '¿Eliminar este paquete? Se conservará tu historial.',
  ],
  'all': [
    'Tüm yüklü paketler',
    'All installed packs',
    'Alle installierten Pakete',
    'Tous les packs installés',
    'Todos los paquetes instalados',
  ],
  'filter': [
    'Bulmaca paketi',
    'Puzzle pack',
    'Aufgabenpaket',
    'Pack d’exercices',
    'Paquete de ejercicios',
  ],
  'mixed': ['Karışık', 'Mixed', 'Gemischt', 'Mixte', 'Mixto'],
  'offlineInfo': [
    'Paketleri indir, internet olmadan antrenman yap.',
    'Download packs and practice without internet.',
    'Lade Pakete herunter und trainiere offline.',
    'Téléchargez des packs et entraînez-vous hors ligne.',
    'Descarga paquetes y practica sin conexión.',
  ],
  'installedPacks': [
    'İndirilen paketler',
    'Downloaded packs',
    'Heruntergeladene Pakete',
    'Packs téléchargés',
    'Paquetes descargados',
  ],
  'installedPuzzles': [
    'İndirilen bulmacalar',
    'Downloaded puzzles',
    'Heruntergeladene Aufgaben',
    'Exercices téléchargés',
    'Ejercicios descargados',
  ],
  'downloading': [
    'İndiriliyor',
    'Downloading',
    'Wird heruntergeladen',
    'Téléchargement',
    'Descargando',
  ],
  'preparing': [
    'Paket hazırlanıyor',
    'Preparing pack',
    'Paket wird vorbereitet',
    'Préparation du pack',
    'Preparando paquete',
  ],
  'legacy': [
    'Önceki paketler',
    'Previous packs',
    'Frühere Pakete',
    'Anciens packs',
    'Paquetes anteriores',
  ],
  'allLevels': [
    'Tüm seviyeler',
    'All levels',
    'Alle Niveaus',
    'Tous les niveaux',
    'Todos los niveles',
  ],
  'progress': [
    'Oturum ilerlemesi',
    'Session progress',
    'Sitzungsfortschritt',
    'Progression de la session',
    'Progreso de la sesión',
  ],

  'puzzles': ['bulmaca', 'puzzles', 'Aufgaben', 'exercices', 'ejercicios'],
};

String _packText(BuildContext context, String key) {
  final index = [
    'tr',
    'en',
    'de',
    'fr',
    'es',
  ].indexOf(Localizations.localeOf(context).languageCode);
  return _packStrings[key]![index < 0 ? 1 : index];
}

class OfflinePracticePage extends StatelessWidget {
  const OfflinePracticePage({super.key, this.ownerKey = 'offline_device'});
  final String ownerKey;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => OfflinePracticeProvider(ownerKey)..initialize(),
    child: const _OfflineView(),
  );
}

class _OfflineView extends StatefulWidget {
  const _OfflineView();
  @override
  State<_OfflineView> createState() => _OfflineViewState();
}

class _OfflineViewState extends State<_OfflineView> {
  static const _packIds = [
    'beginner-2500',
    'easy-2500',
    'intermediate-2500',
    'hard-2500',
    'expert-2500',
    'mixed-2500',
  ];

  AppLocalizations get l => AppLocalizations.of(context);

  String t(String key) => _packText(context, key);

  String get locale => Localizations.localeOf(context).languageCode;

  String number(int value) => NumberFormat.decimalPattern(locale).format(value);

  String _name(String id) => switch (id) {
    'beginner-2500' => l.practiceBeginner,
    'easy-2500' => l.practiceEasy,
    'intermediate-2500' => l.practiceIntermediate,
    'hard-2500' => l.practiceHard,
    'expert-2500' => l.practiceExpert,
    'mixed-2500' => t('mixed'),
    _ => id,
  };

  String _range(String id) => switch (id) {
    'beginner-2500' => '800–1199',
    'easy-2500' => '1200–1599',
    'intermediate-2500' => '1600–1999',
    'hard-2500' => '2000–2399',
    'expert-2500' => '2400–3200',
    'mixed-2500' => t('allLevels'),
    _ => '',
  };

  IconData _icon(String id) => switch (id) {
    'beginner-2500' => Icons.school_outlined,
    'easy-2500' => Icons.lightbulb_outline,
    'intermediate-2500' => Icons.insights,
    'hard-2500' => Icons.local_fire_department_outlined,
    'expert-2500' => Icons.emoji_events_outlined,
    'mixed-2500' => Icons.shuffle,
    _ => Icons.folder_outlined,
  };

  Future<void> _confirmDelete(OfflinePracticeProvider p, String id) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(t('confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(t('delete')),
          ),
        ],
      ),
    );

    if (!mounted || result != true) return;

    await p.delete(id);
  }

  Widget _panel(Widget child) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(padding: const EdgeInsets.all(14), child: child),
    );
  }

  Widget _summary(List<OfflinePracticePack> installed) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final current = installed
        .where((pack) => _packIds.contains(pack.id))
        .toList();

    final total = current.fold<int>(0, (sum, pack) => sum + pack.count);

    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.cloud_off, color: colors.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  t('offlineInfo'),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: current.length / _packIds.length,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _summaryMetric(
                  t('installedPacks'),
                  '${current.length} / ${_packIds.length}',
                ),
              ),
              Expanded(
                child: _summaryMetric(t('installedPuzzles'), number(total)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryMetric(String label, String value) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _levelBars(String id) {
    final level = _packIds.indexOf(id) + 1;

    if (level < 1 || level > 5) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        for (var i = 0; i < 5; i++)
          Expanded(
            child: Container(
              height: 4,
              margin: EdgeInsets.only(right: i == 4 ? 0 : 4),
              decoration: BoxDecoration(
                color: i < level ? colors.primary : colors.outlineVariant,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }

  Widget _packCard(
    OfflinePracticeProvider p,
    String id,
    OfflinePracticePack? installed,
    OfflinePracticePack? remote,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pack = installed ?? remote;
    final isInstalled = installed != null;
    final downloading = p.installingPackId == id;
    final progress = p.downloadProgress ?? 0;
    final updateAvailable =
        installed != null &&
        remote != null &&
        remote.version > installed.version;

    final range = _range(id);
    final count = pack?.count ?? 2500;
    final size = remote?.sizeBytes ?? 0;

    final details = [
      if (range.isNotEmpty) range,
      '${number(count)} ${t('puzzles')}',
      if (size > 0) '${number((size / 1024).ceil())} KB',
    ];

    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _icon(id),
                  color: colors.onPrimaryContainer,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pack?.name(locale) ?? _name(id),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(details.join(' · '), style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (isInstalled) Icon(Icons.check_circle, color: colors.primary),
            ],
          ),
          if (_packIds.contains(id) && id != 'mixed-2500') ...[
            const SizedBox(height: 12),
            _levelBars(id),
          ],
          const SizedBox(height: 12),
          if (downloading) ...[
            LinearProgressIndicator(
              value: progress,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 8),
            Text(
              progress >= 1
                  ? t('preparing')
                  : '${t('downloading')} %${(progress * 100).floor()}',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ] else if (isInstalled) ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: p.busy ? null : () => p.startPack(id),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(l.practiceStart),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: t('delete'),
                  onPressed: p.busy ? null : () => _confirmDelete(p, id),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            if (updateAvailable)
              OutlinedButton.icon(
                onPressed: p.busy ? null : () => p.install(remote),
                icon: const Icon(Icons.system_update),
                label: Text(t('update')),
              ),
          ] else
            FilledButton.tonalIcon(
              onPressed: p.busy || remote == null
                  ? null
                  : () => p.install(remote),
              icon: const Icon(Icons.download_outlined),
              label: Text(t('download')),
            ),
        ],
      ),
    );
  }

  Widget _history(OfflinePracticeProvider p) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        title: Text(l.practiceHistory),
        leading: const Icon(Icons.history),
        children: [
          if (p.history.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l.practiceNoHistory),
            ),
          for (final a in p.history)
            ListTile(
              leading: Icon(
                a.outcome == PracticePuzzleOutcome.solved
                    ? Icons.check_circle_outline
                    : Icons.info_outline,
              ),
              title: Text('${l.practiceRating}: ${a.rating}'),
              subtitle: Text(
                '${l.practiceMistakes}: ${a.wrongMoves} · '
                '${l.practiceHints}: ${a.hintCount}',
              ),
              trailing: Text(switch (a.outcome) {
                PracticePuzzleOutcome.solved => l.practiceSolved,
                PracticePuzzleOutcome.skipped => l.practiceSkipped,
                PracticePuzzleOutcome.solutionRevealed => l.practiceRevealed,
              }),
            ),
        ],
      ),
    );
  }

  Widget _catalog(OfflinePracticeProvider p) {
    final installed = {for (final pack in p.installed) pack.id: pack};

    final remote = {for (final pack in p.catalog) pack.id: pack};

    final legacy = p.installed
        .where((pack) => !_packIds.contains(pack.id))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _summary(p.installed),
        const SizedBox(height: 20),

        if (p.catalogBusy) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
        ],

        if (p.catalogFailed) ...[
          _panel(Text(t('unavailable'))),
          const SizedBox(height: 12),
        ] else if (p.catalogLoaded && !_packIds.any(remote.containsKey)) ...[
          _panel(Text(t('noAvailable'))),
          const SizedBox(height: 12),
        ],

        if (p.empty) ...[
          _panel(
            Column(
              children: [
                Icon(
                  Icons.emoji_events_outlined,
                  size: 36,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 8),
                Text(l.practiceCompleted),
                TextButton(
                  onPressed: p.busy ? null : p.finish,
                  child: Text(l.practiceFinish),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        Text(t('catalog'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),

        for (final id in _packIds) ...[
          _packCard(p, id, installed[id], remote[id]),
          const SizedBox(height: 10),
        ],

        if (legacy.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(t('legacy'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),

          for (final pack in legacy) ...[
            _packCard(p, pack.id, pack, remote[pack.id]),
            const SizedBox(height: 10),
          ],
        ],

        const SizedBox(height: 12),
        _history(p),
      ],
    );
  }

  Widget _gameMetric(String label, int value, IconData icon) {
    final theme = Theme.of(context);

    return Expanded(
      child: _panel(
        Column(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 32,
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _game(OfflinePracticeProvider p) {
    final engine = p.engine!;
    final puzzle = engine.puzzle!;
    final theme = Theme.of(context);
    final active = puzzle.outcome == null;
    final total = engine.totalPuzzles;

    String title = offlineLabel(context);

    for (final pack in p.installed) {
      if (pack.id == engine.packId) {
        title = pack.name(locale);
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text(t('progress'))),
                  Text('${number(engine.puzzleNumber)} / ${number(total)}'),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: total == 0 ? 0 : engine.puzzleNumber / total,
                borderRadius: BorderRadius.circular(8),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            _gameMetric(l.practiceRating, puzzle.rating, Icons.bar_chart),
            const SizedBox(width: 8),
            _gameMetric(l.practiceMistakes, puzzle.wrongMoves, Icons.close),
            const SizedBox(width: 8),
            _gameMetric(
              l.practiceHints,
              puzzle.hintCount,
              Icons.lightbulb_outline,
            ),
          ],
        ),

        const SizedBox(height: 12),

        AspectRatio(
          aspectRatio: 1,
          child: GamePuzzleBoard(
            key: ValueKey('${engine.sessionId}-${puzzle.puzzleId}'),
            fen: puzzle.fen,
            playedMoves: puzzle.playedMoves,
            enabled: active && !p.busy,
            onMove: p.move,
            hintMove: p.hint,
            enhancedFeedback: true,
            moveCorrect: p.correct,
            puzzleSolved: puzzle.outcome == PracticePuzzleOutcome.solved,
            keepSolved: true,
            feedbackVersion: p.version,
            correctLabel: l.correctMove,
            wrongLabel: l.practiceWrongMove,
          ),
        ),

        const SizedBox(height: 16),

        if (p.solution.isNotEmpty) ...[
          _panel(Text('${l.practiceSolution}: ${p.solution.join(' ')}')),
          const SizedBox(height: 12),
        ],

        if (active)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: p.busy ? null : p.useHint,
                icon: const Icon(Icons.lightbulb_outline),
                label: Text(l.practiceHint),
              ),
              OutlinedButton.icon(
                onPressed: p.busy ? null : p.skip,
                icon: const Icon(Icons.skip_next),
                label: Text(l.practiceSkip),
              ),
              OutlinedButton.icon(
                onPressed: p.busy ? null : p.reveal,
                icon: const Icon(Icons.visibility_outlined),
                label: Text(l.practiceShowSolution),
              ),
            ],
          )
        else ...[
          FilledButton.icon(
            onPressed: p.busy ? null : p.next,
            icon: const Icon(Icons.arrow_forward),
            label: Text(l.practiceNextPuzzle),
          ),
        ],

        const SizedBox(height: 8),

        TextButton.icon(
          onPressed: p.busy ? null : p.finish,
          icon: const Icon(Icons.flag_outlined),
          label: Text(l.practiceFinish),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<OfflinePracticeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(offlineLabel(context)),
        actions: [
          if (!p.playing)
            IconButton(
              tooltip: t('refresh'),
              onPressed: p.catalogBusy || p.busy ? null : p.refreshCatalog,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (p.busy && p.installingPackId == null)
                    const LinearProgressIndicator(),

                  if (p.failed) ...[
                    _panel(
                      Row(
                        children: [
                          Expanded(child: Text(l.practiceRequestFailed)),
                          TextButton(
                            onPressed: p.busy ? null : p.load,
                            child: Text(l.practiceRetry),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (p.playing) _game(p) else _catalog(p),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
