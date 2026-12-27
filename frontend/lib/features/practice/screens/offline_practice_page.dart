import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/chess_theme_localizer.dart';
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
  PracticeDifficulty? difficulty;
  final selected = <String>{};

  String difficultyLabel(AppLocalizations l, PracticeDifficulty? d) =>
      switch (d) {
        null => l.practiceAny,
        PracticeDifficulty.beginner => l.practiceBeginner,
        PracticeDifficulty.easy => l.practiceEasy,
        PracticeDifficulty.intermediate => l.practiceIntermediate,
        PracticeDifficulty.hard => l.practiceHard,
        PracticeDifficulty.expert => l.practiceExpert,
        PracticeDifficulty.master => l.practiceMaster,
      };

  Future<void> _confirmDelete(OfflinePracticeProvider p, String id) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(_packText(context, 'confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_packText(context, 'delete')),
          ),
        ],
      ),
    );
    if (!mounted || result != true) return;
    await p.delete(id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<OfflinePracticeProvider>();
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final puzzle = p.engine?.puzzle;
    final installed = {for (final pack in p.installed) pack.id: pack};
    final remote = {for (final pack in p.catalog) pack.id: pack};
    final visibleThemes = selected.intersection(p.themes.toSet());
    return Scaffold(
      appBar: AppBar(title: Text(offlineLabel(context))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (p.busy) const LinearProgressIndicator(),
                  if (p.failed) ...[
                    Text(l.practiceRequestFailed),
                    TextButton(
                      onPressed: p.busy ? null : p.load,
                      child: Text(l.practiceRetry),
                    ),
                  ],
                  if (p.playing && puzzle != null) ...[
                    Text(
                      '${l.practiceRating}: ${puzzle.rating} · ${l.practiceMistakes}: ${puzzle.wrongMoves} · ${l.practiceHints}: ${puzzle.hintCount}',
                    ),
                    AspectRatio(
                      aspectRatio: 1,
                      child: GamePuzzleBoard(
                        key: ValueKey(
                          '${p.engine!.sessionId}-${puzzle.puzzleId}',
                        ),
                        fen: puzzle.fen,
                        playedMoves: puzzle.playedMoves,
                        enabled: puzzle.outcome == null && !p.busy,
                        onMove: p.move,
                        hintMove: p.hint,
                        enhancedFeedback: true,
                        moveCorrect: p.correct,
                        puzzleSolved:
                            puzzle.outcome == PracticePuzzleOutcome.solved,
                        keepSolved: true,
                        feedbackVersion: p.version,
                        correctLabel: l.correctMove,
                        wrongLabel: l.practiceWrongMove,
                      ),
                    ),
                    if (p.solution.isNotEmpty)
                      Text('${l.practiceSolution}: ${p.solution.join(' ')}'),
                    if (puzzle.outcome == null)
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: p.busy ? null : p.useHint,
                            child: Text(l.practiceHint),
                          ),
                          TextButton(
                            onPressed: p.busy ? null : p.skip,
                            child: Text(l.practiceSkip),
                          ),
                          TextButton(
                            onPressed: p.busy ? null : p.reveal,
                            child: Text(l.practiceShowSolution),
                          ),
                        ],
                      )
                    else
                      FilledButton(
                        onPressed: p.busy ? null : p.next,
                        child: Text(l.practiceNextPuzzle),
                      ),
                    TextButton(
                      onPressed: p.busy ? null : p.finish,
                      child: Text(l.practiceFinish),
                    ),
                  ] else ...[
                    Text(
                      _packText(context, 'catalog'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (p.catalogBusy) const LinearProgressIndicator(),
                    OutlinedButton.icon(
                      onPressed: p.busy || p.catalogBusy
                          ? null
                          : p.refreshCatalog,
                      icon: const Icon(Icons.refresh),
                      label: Text(_packText(context, 'refresh')),
                    ),
                    if (p.catalogFailed)
                      Text(_packText(context, 'unavailable'))
                    else if (!p.catalogLoaded && !p.catalogBusy)
                      Text(_packText(context, 'noCatalog'))
                    else if (p.catalogLoaded && p.catalog.isEmpty)
                      Text(_packText(context, 'noAvailable')),
                    for (final pack in p.installed)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pack.name(locale),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${_packText(context, 'installed')} · ${pack.count} ${_packText(context, 'puzzles')} · v${pack.version}',
                              ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  if (remote[pack.id] != null &&
                                      remote[pack.id]!.version > pack.version)
                                    FilledButton.tonalIcon(
                                      onPressed: p.busy
                                          ? null
                                          : () => p.install(remote[pack.id]!),
                                      icon: const Icon(Icons.system_update),
                                      label: Text(_packText(context, 'update')),
                                    ),
                                  OutlinedButton.icon(
                                    onPressed: p.busy
                                        ? null
                                        : () => _confirmDelete(p, pack.id),
                                    icon: const Icon(Icons.delete_outline),
                                    label: Text(_packText(context, 'delete')),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    for (final pack in p.catalog.where(
                      (pack) => !installed.containsKey(pack.id),
                    ))
                      Card(
                        child: ListTile(
                          title: Text(pack.name(locale)),
                          subtitle: Text(
                            '${_packText(context, 'available')} · ${pack.count} ${_packText(context, 'puzzles')} · ${(pack.sizeBytes / 1024).ceil()} KB',
                          ),
                          trailing: IconButton(
                            tooltip: packLabel(context),
                            onPressed: p.busy ? null : () => p.install(pack),
                            icon: const Icon(Icons.download),
                          ),
                        ),
                      ),
                    if (p.installed.isEmpty)
                      Text(_packText(context, 'empty'))
                    else ...[
                      if (p.empty) Text(l.practiceNoStats),
                      Text(_packText(context, 'filter')),
                      DropdownButton<String>(
                        isExpanded: true,
                        value: p.packId ?? '',
                        items: [
                          DropdownMenuItem(
                            value: '',
                            child: Text(_packText(context, 'all')),
                          ),
                          for (final pack in p.installed)
                            DropdownMenuItem(
                              value: pack.id,
                              child: Text(
                                pack.name(locale),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: p.busy
                            ? null
                            : (id) {
                                setState(selected.clear);
                                p.selectPack(id == '' ? null : id);
                              },
                      ),
                      DropdownButton<PracticeDifficulty?>(
                        isExpanded: true,
                        value: difficulty,
                        items: [
                          for (final d in <PracticeDifficulty?>[
                            null,
                            ...PracticeDifficulty.values,
                          ])
                            DropdownMenuItem(
                              value: d,
                              child: Text(difficultyLabel(l, d)),
                            ),
                        ],
                        onChanged: p.busy
                            ? null
                            : (d) => setState(() => difficulty = d),
                      ),
                      Text(l.practiceThemes),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final t in p.themes)
                            FilterChip(
                              label: Text(ChessThemeLocalizer.nameOf(l, t)),
                              selected: visibleThemes.contains(t),
                              onSelected: p.busy
                                  ? null
                                  : (v) => setState(() {
                                      selected.retainAll(p.themes);
                                      if (!v) {
                                        selected.remove(t);
                                      } else if (selected.length < 10) {
                                        selected.add(t);
                                      }
                                    }),
                            ),
                        ],
                      ),
                      FilledButton(
                        onPressed: p.busy
                            ? null
                            : () => p.start(difficulty, visibleThemes.toList()),
                        child: Text(l.practiceStart),
                      ),
                    ],
                    Text(
                      l.practiceHistory,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (p.history.isEmpty) Text(l.practiceNoHistory),
                    for (final a in p.history)
                      ListTile(
                        title: Text('${l.practiceRating}: ${a.rating}'),
                        subtitle: Text(
                          '${l.practiceMistakes}: ${a.wrongMoves} · ${l.practiceHints}: ${a.hintCount}',
                        ),
                        trailing: Text(switch (a.outcome) {
                          PracticePuzzleOutcome.solved => l.practiceSolved,
                          PracticePuzzleOutcome.skipped => l.practiceSkipped,
                          PracticePuzzleOutcome.solutionRevealed =>
                            l.practiceRevealed,
                        }),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
