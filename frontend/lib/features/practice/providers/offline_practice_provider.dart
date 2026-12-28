import 'package:flutter/foundation.dart';

import '../../../core/database/local_database.dart';
import '../models/offline_practice_attempt.dart';
import '../models/offline_practice_pack.dart';
import '../models/practice_enums.dart';
import '../repositories/offline_practice_repository.dart';
import '../services/offline_practice_engine.dart';
import '../services/offline_practice_pack_service.dart';

class OfflinePracticeProvider extends ChangeNotifier {
  OfflinePracticeProvider(this.ownerKey);
  final String ownerKey;
  static final repository = OfflinePracticeRepository(LocalDatabase());
  final service = OfflinePracticePackService(repository);
  OfflinePracticeEngine? engine;
  bool busy = false, failed = false, empty = false, disposed = false;
  bool catalogFailed = false, catalogLoaded = false, catalogBusy = false;
  String? hint, packId;
  String? installingPackId;
  double? downloadProgress;
  bool? correct;
  int version = 0;
  List<String> solution = [], themes = [];
  List<OfflinePracticeAttempt> history = [];
  List<OfflinePracticePack> installed = [], catalog = [];

  Future<bool> run(Future<void> Function() action) async {
    if (busy || disposed) return false;
    busy = true;
    failed = false;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (_) {
      failed = true;
      return false;
    } finally {
      busy = false;
      if (!disposed) notifyListeners();
    }
  }

  Future<void> reload() async {
    installed = await repository.installedPacks();
    if (packId != null && !installed.any((p) => p.id == packId)) packId = null;
    themes = await repository.availableThemes(packId: packId);
    history = await repository.history(ownerKey);
  }

  // Local load never downloads anything; usable without internet.
  Future<bool> load() => run(reload);
  Future<void> initialize() async {
    await load();
    if (!disposed) await refreshCatalog();
  }

  Future<void> refreshCatalog() async {
    if (catalogBusy || disposed) return;
    catalogBusy = true;
    notifyListeners();
    try {
      catalog = await service.catalog();
      catalogLoaded = true;
      catalogFailed = false;
    } catch (_) {
      catalogFailed = true;
    } finally {
      catalogBusy = false;
      if (!disposed) notifyListeners();
    }
  }

  bool get playing => engine?.puzzle != null && engine?.finished == false;
  Future<bool> install(OfflinePracticePack pack) => run(() async {
    if (playing) {
      throw StateError('Finish practice before changing packs');
    }

    installingPackId = pack.id;
    downloadProgress = 0;

    if (!disposed) notifyListeners();

    try {
      await service.install(
        pack,
        onProgress: (received, total) {
          if (disposed || total <= 0) return;

          final progress = (received / total).clamp(0.0, 1.0).toDouble();

          if ((progress * 100).floor() !=
              ((downloadProgress ?? 0) * 100).floor()) {
            downloadProgress = progress;
            notifyListeners();
          }
        },
      );

      await reload();
    } finally {
      installingPackId = null;
      downloadProgress = null;
    }
  });

  Future<bool> delete(String id) => run(() async {
    if (playing) throw StateError('Finish practice before changing packs');
    await repository.deletePack(id);
    await reload();
  });
  Future<bool> selectPack(String? id) => run(() async {
    if (playing) throw StateError('Practice is active');
    packId = id;
    themes = await repository.availableThemes(packId: packId);
  });
  Future<bool> start(PracticeDifficulty? difficulty, List<String> selected) =>
      run(() async {
        engine = OfflinePracticeEngine(
          repository,
          ownerKey: ownerKey,
          difficulty: difficulty,
          themes: selected,
          packId: packId,
        );
        await advance();
      });
  Future<bool> startPack(String id) => run(() async {
    if (playing) throw StateError('Practice is active');

    if (!installed.any((pack) => pack.id == id)) {
      throw StateError('Pack is not installed');
    }

    packId = id;

    engine = OfflinePracticeEngine(repository, ownerKey: ownerKey, packId: id);

    await advance();
  });

  Future<void> reloadHistory() async {
    history = await repository.history(ownerKey);
  }

  Future<void> advance() async {
    empty = !await engine!.nextPuzzle();
    hint = null;
    correct = null;
    solution = [];
    version++;
  }

  Future<bool> next() => run(advance);
  Future<bool> move(String uci) => run(() async {
    final result = await engine!.submitMove(uci);
    correct = result.isCorrect;
    hint = null;
    version++;
    if (result.puzzleSolved) await reloadHistory();
  });
  Future<bool> useHint() => run(() async {
    hint = await engine!.useHint();
  });
  Future<bool> skip() => run(() async {
    await engine!.skip();
    hint = null;
    await reloadHistory();
  });
  Future<bool> reveal() => run(() async {
    solution = await engine!.revealSolution();
    hint = null;
    await reloadHistory();
  });
  Future<bool> finish() => run(() async {
    await engine!.finish();
    engine = null;
    empty = false;
    await reload();
  });
  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}
