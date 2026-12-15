import { inject as w117Inject } from '@angular/core';
import { toSignal as w117ToSignal } from '@angular/core/rxjs-interop';
import { TranslocoService as W117TranslocoService } from '@jsverse/transloco';
import { featureLocale } from '../../../core/i18n/feature-locale';
import { featureErrorTranslationKey } from '../../../core/i18n/feature-error-localization';
import { TranslocoPipe, TranslocoService } from '@jsverse/transloco';
import {
  ChangeDetectionStrategy,
  Component,
  computed,
  DestroyRef,
  effect,
  inject,
  signal,
  untracked,
  viewChild,
} from '@angular/core';

import { DatePipe, DecimalPipe } from '@angular/common';

import { PracticeStore } from '../../../core/services/practice-store';
import { ClientId } from '../../../core/services/client-id';
import { isGuid } from '../../../core/models/feature-validation';
import { AuthSessionStore } from '../../../core/services/auth-session-store';

import { ChessEngine } from '../../../core/chess/chess-engine';
import { Chessboard } from '../../../shared/components/chessboard/chessboard';

import type {
  PracticeSessionResponse,
} from '../../../core/models/practice';

type Difficulty = 1 | 2 | 3 | 4 | 5 | 6 | null;

enum PracticeAction {
  Move = 1,
  Hint = 2,
  Skip = 3,
  RevealSolution = 4,
  NextPuzzle = 5,
  Finish = 6,
}

@Component({
  selector: 'app-practice-dashboard',
  standalone: true,
  imports: [TranslocoPipe, Chessboard, DatePipe, DecimalPipe],
  templateUrl: './practice-dashboard.html',
  styleUrl: './practice-dashboard.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class PracticeDashboard {
  private readonly w117Translation = w117Inject(W117TranslocoService);

  private readonly w117Language = w117ToSignal(
    this.w117Translation.langChanges$,
    { initialValue: this.w117Translation.getActiveLang() },
  );

  readonly w117Locale = (): string =>
    featureLocale(this.w117Language());

  readonly w117ErrorKey = featureErrorTranslationKey;

  private readonly w114Transloco = inject(TranslocoService);

  readonly store = inject(PracticeStore);
  readonly auth = inject(AuthSessionStore);

  private readonly destroyRef = inject(DestroyRef);
  private readonly clientId = inject(ClientId);

  readonly restoringSession = signal(false);
  readonly recoveryRequired = signal(false);

  readonly historyPage = signal(1);
  readonly historyOutcome = signal<number | null>(null);

  readonly historyFilters: readonly {
    value: number | null;
    label: string;
  }[] = [
    { value: null, label: 'webPracticeAll' },
    { value: 1, label: 'webGameSolved' },
    { value: 2, label: 'webGameSkipped' },
    { value: 3, label: 'webGameRevealed' },
  ];

  private statisticsRevision = 0;
  private statisticsTimer:
    ReturnType<typeof setTimeout> | null = null;

  private statisticsKey: string | null = null;

  readonly maximumThemes = 10;

  readonly difficulties: readonly {
    value: Difficulty;
    label: string;
  }[] = [
    { value: null, label: 'webPracticeMixed' },
    { value: 1, label: 'webPracticeBeginner' },
    { value: 2, label: 'webPracticeEasy' },
    { value: 3, label: 'webPracticeMedium' },
    { value: 4, label: 'webPracticeHard' },
    { value: 5, label: 'webPracticeExpert' },
    { value: 6, label: 'webPracticeMaster' },
  ];

  readonly difficulty = signal<Difficulty>(null);
  readonly selectedThemes = signal<readonly string[]>([]);
  readonly themeQuery = signal('');
  readonly working = signal(false);
  readonly message = signal('');

  private destroyed = false;
  private revision = 0;

  readonly session = this.store.session;

  private readonly board = viewChild(Chessboard);

  private readonly displayedFen = signal<string | null>(null);

  readonly flipped = signal(false);

  readonly feedbackKind = signal<'neutral' | 'correct' | 'wrong'>(
    'neutral',
  );

  private orientationKey: string | null = null;

  private feedbackTimer:
    ReturnType<typeof setTimeout> | null = null;

  readonly boardFen = computed(() =>
    this.displayedFen() ?? this.resolveFen(this.session()),
  );

  readonly puzzleCompleted = computed(() => {
    const outcome = this.store.puzzle()?.outcome;

    return outcome !== null && outcome !== undefined;
  });

  readonly actionLocked = computed(() =>
    this.restoringSession()
    || this.recoveryRequired()
    || !this.active()
    || this.working()
    || this.store.busy()
    || this.store.pending() !== null,
  );

  readonly canMove = computed(() =>
    !this.actionLocked()
    && this.store.canAct()
    && !this.puzzleCompleted()
    && this.boardFen() !== null,
  );

  readonly canNext = computed(() =>
    !this.actionLocked()
    && this.store.canAct()
    && this.puzzleCompleted(),
  );

  readonly canFinish = computed(() =>
    !this.actionLocked()
    && this.store.canAct(),
  );

  readonly outcomeLabel = computed(() => {
    const outcome = this.store.puzzle()?.outcome;

    switch (outcome) {
      case 1:
      case 'Solved':
        return 'webGamePuzzleSolved';

      case 2:
      case 'Skipped':
        return 'webPracticePuzzleSkipped';

      case 3:
      case 'SolutionRevealed':
        return 'webPracticeSolutionRevealed';

      default:
        return '';
    }
  });

  readonly completionLabel = computed(() => {
    switch (this.session()?.status) {
      case 2:
      case 'PoolExhausted':
        return 'webPracticePoolExhausted';

      case 3:
      case 'Completed':
        return 'webPracticeCompleted';

      case 4:
      case 'Abandoned':
        return 'Antrenman sona erdi.';

      default:
        return '';
    }
  });

  readonly active = computed(() => {
    const status = this.session()?.status;

    return status === 1 || status === 'Active';
  });

  readonly configurationLocked = computed(() =>
    this.restoringSession()
    || this.recoveryRequired()
    || this.active()
    || this.working()
    || this.store.busy()
    || this.store.pending() !== null,
  );

  readonly availableThemes = computed(() =>
    [...new Set(this.store.themes.data() ?? [])]
      .sort((a, b) => a.localeCompare(b)),
  );

  readonly filteredThemes = computed(() => {
    const query = this.themeQuery().trim().toLowerCase();

    return this.availableThemes().filter(theme =>
      this.themeLabel(theme).toLowerCase().includes(query)
      || theme.toLowerCase().includes(query),
    );
  });

  readonly canStart = computed(() =>
    !this.configurationLocked()
    && !this.store.themes.loading()
    && this.selectedThemes().length <= this.maximumThemes,
  );

  constructor() {
    effect(() => {
      const session = this.session();
      const working = this.working();

      untracked(() => {
        if (session) {
          this.persistActiveSession(session);
          this.scheduleStatisticsRefresh(session);
        }

        if (!working) {
          this.synchronizeBoard(session);
        }
      });
    });

    effect(() => {
      const generation = this.auth.generation();

      untracked(() => {
        this.revision++;
        this.working.set(false);
        this.message.set('');
        this.displayedFen.set(null);
        this.orientationKey = null;
        this.flipped.set(false);
        this.feedbackKind.set('neutral');

        this.restoringSession.set(false);
        this.recoveryRequired.set(false);

        this.statisticsRevision++;
        this.statisticsKey = null;

        this.historyPage.set(1);
        this.historyOutcome.set(null);

        if (this.statisticsTimer !== null) {
          clearTimeout(this.statisticsTimer);
          this.statisticsTimer = null;
        }

        if (this.feedbackTimer !== null) {
          clearTimeout(this.feedbackTimer);
          this.feedbackTimer = null;
        }

        void this.initialize(generation);
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.revision++;
      this.statisticsRevision++;

      if (this.statisticsTimer !== null) {
        clearTimeout(this.statisticsTimer);
      }

      if (this.feedbackTimer !== null) {
        clearTimeout(this.feedbackTimer);
      }
    });
  }

  selectDifficulty(value: Difficulty): void {
    if (!this.configurationLocked()) {
      this.difficulty.set(value);
    }
  }

  updateThemeQuery(event: Event): void {
    const target = event.target;

    if (target instanceof HTMLInputElement) {
      this.themeQuery.set(target.value);
    }
  }

  isThemeSelected(theme: string): boolean {
    return this.selectedThemes().includes(theme);
  }

  toggleTheme(theme: string): void {
    if (
      this.configurationLocked()
      || !this.availableThemes().includes(theme)
    ) {
      return;
    }

    const selected = this.selectedThemes();

    if (selected.includes(theme)) {
      this.selectedThemes.set(
        selected.filter(item => item !== theme),
      );

      this.message.set('');
      return;
    }

    if (selected.length >= this.maximumThemes) {
      this.message.set('webPracticeThemeLimit');
      return;
    }

    this.selectedThemes.set([...selected, theme]);
    this.message.set('');
  }

  clearThemes(): void {
    if (!this.configurationLocked()) {
      this.selectedThemes.set([]);
      this.message.set('');
    }
  }

  themeLabel(theme: string): string {
    return theme
      .replace(/([a-z0-9])([A-Z])/g, '$1 $2')
      .replace(/[_-]+/g, ' ')
      .replace(/^./, value => value.toUpperCase());
  }

  async reloadThemes(): Promise<void> {
    await this.store.loadThemes();
  }

  async startPractice(): Promise<void> {
    if (!this.canStart()) {
      return;
    }

    const revision = ++this.revision;
    const generation = this.auth.generation();

    this.working.set(true);
    this.message.set('');

    try {
      if (this.session() && !this.store.resetGame()) {
        return;
      }

      this.displayedFen.set(null);
      this.orientationKey = null;

      const result = await this.store.start({
        difficulty: this.difficulty(),
        themes: [...this.selectedThemes()],
      });

      if (!this.isCurrent(revision, generation)) {
        return;
      }

      if (!result) {
        this.message.set('webPracticeStartFailed');
        return;
      }

      this.synchronizeBoard(result);

      this.message.set(
        result.puzzle
          ? 'webPracticeSessionReady'
          : 'webPracticeNoMatchingPuzzles',
      );
    } finally {
      if (this.isCurrent(revision, generation)) {
        this.working.set(false);
      }
    }
  }

  async recoverPending(): Promise<void> {
    if (
      this.working()
      || this.store.busy()
      || !this.store.pending()
    ) {
      return;
    }

    const revision = ++this.revision;
    const generation = this.auth.generation();

    this.working.set(true);
    this.message.set('');

    try {
      await this.store.restorePendingOperation();

      if (this.isCurrent(revision, generation)) {
        this.message.set(
          this.store.pending()
            ? 'webPracticePendingUnconfirmed'
            : 'webPracticeSessionRecovered',
        );
      }
    } finally {
      if (this.isCurrent(revision, generation)) {
        this.working.set(false);
      }
    }
  }

  async submitMove(move: string): Promise<void> {
    if (!this.canMove()) {
      return;
    }

    await this.executeAction(PracticeAction.Move, move);
  }

  async useHint(): Promise<void> {
    if (this.canMove()) {
      await this.executeAction(PracticeAction.Hint);
    }
  }

  async skipPuzzle(): Promise<void> {
    if (
      this.canMove()
      && window.confirm(this.w114Transloco.translate('webPracticeConfirmSkip'))
    ) {
      await this.executeAction(PracticeAction.Skip);
    }
  }

  async revealSolution(): Promise<void> {
    if (
      this.canMove()
      && window.confirm(this.w114Transloco.translate('webPracticeConfirmReveal'))
    ) {
      await this.executeAction(PracticeAction.RevealSolution);
    }
  }

  async nextPuzzle(): Promise<void> {
    if (this.canNext()) {
      await this.executeAction(PracticeAction.NextPuzzle);
    }
  }

  async finishPractice(): Promise<void> {
    if (
      this.canFinish()
      && window.confirm(this.w114Transloco.translate('webPracticeConfirmFinish'))
    ) {
      await this.executeAction(PracticeAction.Finish);
    }
  }

  async refreshSession(): Promise<void> {
    if (this.store.pending()) {
      await this.recoverPending();
      return;
    }

    const session = this.session();

    if (!session || this.working() || this.store.busy()) {
      return;
    }

    const revision = ++this.revision;
    const generation = this.auth.generation();

    this.working.set(true);

    try {
      const result = await this.store.recover(session.sessionId);

      if (this.isCurrent(revision, generation)) {
        if (result) {
          this.synchronizeBoard(result);
        } else {
          this.showFeedback(
            'webPracticeUpdateFailed',
            'wrong',
          );
        }
      }
    } finally {
      if (this.isCurrent(revision, generation)) {
        this.working.set(false);
      }
    }
  }

  private async executeAction(
    action: PracticeAction,
    move?: string,
  ): Promise<void> {
    if (this.actionLocked() || !this.store.canAct()) {
      return;
    }

    const before = this.session();
    const fen = this.boardFen();

    if (!before || !before.puzzle) {
      return;
    }

    let preview: string | null = null;

    if (action === PracticeAction.Move) {
      if (!move || !fen || !ChessEngine.isValidFen(fen)) {
        return;
      }

      preview = new ChessEngine(fen).preview(move);

      if (!preview) {
        return;
      }
    }

    const revision = ++this.revision;
    const generation = this.auth.generation();

    const current = () =>
      this.isCurrent(revision, generation);

    this.working.set(true);

    try {
      const result = await this.store.applyAction(
        action,
        move ?? null,
      );

      if (!current()) {
        return;
      }

      if (!result) {
        this.showFeedback(
          'webPracticeOperationRecovery',
          'wrong',
        );

        return;
      }

      if (
        action === PracticeAction.Move
        && preview
        && fen
      ) {
        if (result.isCorrect === false) {
          await this.board()?.animatePositions(
            [preview, fen],
            current,
          );

          if (current()) {
            this.showFeedback('webGameWrongMove', 'wrong');
          }
        } else if (result.isCorrect === true) {
          const positions: string[] = [preview];

          if (result.opponentMove) {
            const opponent = new ChessEngine(preview);

            if (opponent.play(result.opponentMove)) {
              positions.push(opponent.fen);
            }
          }

          await this.board()?.animatePositions(
            positions,
            current,
          );

          if (current()) {
            this.showFeedback(
              result.puzzle?.outcome === 1
                || result.puzzle?.outcome === 'Solved'
                ? 'webGamePuzzleSolved'
                : 'webGameCorrectMove',
              'correct',
            );
          }
        }
      } else if (action === PracticeAction.Hint) {
        this.showFeedback('webPracticeHintShown', 'neutral');
      } else if (action === PracticeAction.Skip) {
        this.showFeedback('webPracticePuzzleSkipped', 'neutral');
      } else if (action === PracticeAction.RevealSolution) {
        this.showFeedback('webPracticeSolutionRevealed', 'neutral');
      } else if (action === PracticeAction.NextPuzzle) {
        this.showFeedback('webPracticeNewPuzzleReady', 'neutral');
      } else if (action === PracticeAction.Finish) {
        this.showFeedback('webPracticeCompleted', 'correct');
      }

      if (current()) {
        this.synchronizeBoard(this.session());
      }
    } finally {
      if (current()) {
        this.working.set(false);
      }
    }
  }

  private resolveFen(
    session: PracticeSessionResponse | null,
  ): string | null {
    const puzzle = session?.puzzle;

    if (!puzzle || !ChessEngine.isValidFen(puzzle.fen)) {
      return null;
    }

    const engine = new ChessEngine(puzzle.fen);

    for (const move of puzzle.playedMoves) {
      if (!engine.play(move)) {
        return null;
      }
    }

    return engine.fen;
  }

  private synchronizeBoard(
    session: PracticeSessionResponse | null,
  ): void {
    const fen = this.resolveFen(session);

    this.displayedFen.set(fen);

    if (!fen || !session || !session.puzzle) {
      return;
    }

    const key = `${session.sessionId}:${session.puzzle.puzzleId}`;

    if (this.orientationKey !== key) {
      this.orientationKey = key;
      this.flipped.set(new ChessEngine(fen).turn === 'b');
    }
  }

  private showFeedback(
    text: string,
    kind: 'neutral' | 'correct' | 'wrong',
  ): void {
    if (this.feedbackTimer !== null) {
      clearTimeout(this.feedbackTimer);
    }

    this.message.set(text);
    this.feedbackKind.set(kind);

    this.feedbackTimer = setTimeout(() => {
      if (!this.destroyed) {
        this.message.set('');
        this.feedbackKind.set('neutral');
      }
    }, 1000);
  }

  private activeSessionKey(): string {
    const owner = this.auth.isAuthenticated()
      ? `user:${this.auth.userId()}`
      : 'guest';

    return `checkrix-practice-active-v1:${
      encodeURIComponent(owner)
    }:${this.clientId.getClientId()}`;
  }

  private readActiveSession(): string | null {
    try {
      const value = sessionStorage.getItem(
        this.activeSessionKey(),
      );

      return isGuid(value) ? value : null;
    } catch {
      return null;
    }
  }

  private persistActiveSession(
    session: PracticeSessionResponse,
  ): void {
    try {
      const key = this.activeSessionKey();

      if (
        session.status === 1
        || session.status === 'Active'
      ) {
        sessionStorage.setItem(key, session.sessionId);
      } else if (
        sessionStorage.getItem(key) === session.sessionId
      ) {
        sessionStorage.removeItem(key);
      }
    } catch {
      // Storage may be unavailable.
    }
  }

  private restoreConfiguration(
    session: PracticeSessionResponse,
  ): void {
    const difficulty = session.difficulty;

    switch (difficulty) {
      case null:
      case 1:
      case 2:
      case 3:
      case 4:
      case 5:
      case 6:
        this.difficulty.set(difficulty);
        break;
    }

    this.selectedThemes.set(
      [...new Set(session.themes)].slice(
        0,
        this.maximumThemes,
      ),
    );
  }

  async restoreActiveSession(): Promise<void> {
    if (
      this.destroyed
      || this.restoringSession()
      || this.working()
      || this.store.busy()
    ) {
      return;
    }

    if (this.store.pending()) {
      await this.recoverPending();

      const recovered = this.session();

      if (recovered && !this.destroyed) {
        this.restoreConfiguration(recovered);
        this.synchronizeBoard(recovered);
      }

      return;
    }

    const existing = this.session();

    const sessionId = this.active()
      ? existing?.sessionId ?? null
      : this.readActiveSession();

    if (!sessionId) {
      this.recoveryRequired.set(false);
      return;
    }

    const revision = ++this.revision;
    const generation = this.auth.generation();

    this.restoringSession.set(true);
    this.recoveryRequired.set(false);

    try {
      const recovered = await this.store.recover(sessionId);

      if (!this.isCurrent(revision, generation)) {
        return;
      }

      if (recovered) {
        this.restoreConfiguration(recovered);
        this.synchronizeBoard(recovered);
        this.persistActiveSession(recovered);

        return;
      }

      const status = this.store.error()?.status;

      if (status === 404 || status === 410) {
        try {
          sessionStorage.removeItem(
            this.activeSessionKey(),
          );
        } catch {
          // Storage may be unavailable.
        }

        this.store.resetGame();
        this.displayedFen.set(null);
        this.orientationKey = null;

        return;
      }

      this.recoveryRequired.set(true);

      this.message.set(
        'webGameRecoveryFailed',
      );
    } finally {
      if (this.isCurrent(revision, generation)) {
        this.restoringSession.set(false);
      }
    }
  }

  outcomeText(outcome: number | string): string {
    switch (outcome) {
      case 1:
      case 'Solved':
        return 'webPracticeOutcomeSolved';

      case 2:
      case 'Skipped':
        return 'webPracticeOutcomeSkipped';

      case 3:
      case 'SolutionRevealed':
        return 'webPracticeOutcomeRevealed';

      default:
        return 'Bilinmiyor';
    }
  }

  formatDuration(seconds: number): string {
    if (!Number.isFinite(seconds) || seconds < 0) {
      return '—';
    }

    const total = Math.floor(seconds);
    const hours = Math.floor(total / 3600);
    const minutes = Math.floor((total % 3600) / 60);
    const remaining = total % 60;

    if (hours > 0) {
      return `${hours} sa ${minutes} dk`;
    }

    if (minutes > 0) {
      return `${minutes} dk ${remaining} sn`;
    }

    return `${remaining} sn`;
  }

  async refreshStatistics(): Promise<void> {
    if (
      this.destroyed
      || !this.auth.isAuthenticated()
    ) {
      return;
    }

    await Promise.all([
      this.store.loadStats(),
      this.store.loadThemeStats(),
      this.store.loadInsights(),
    ]);
  }

  async refreshPersonalData(): Promise<void> {
    if (
      this.destroyed
      || !this.auth.isAuthenticated()
    ) {
      return;
    }

    await Promise.all([
      this.refreshStatistics(),
      this.loadHistoryPage(this.historyPage()),
    ]);
  }

  async selectHistoryOutcome(
    outcome: number | null,
  ): Promise<void> {
    if (
      !this.auth.isAuthenticated()
      || this.store.history.loading()
    ) {
      return;
    }

    this.historyOutcome.set(outcome);
    this.historyPage.set(1);
    this.store.history.reset();

    await this.loadHistoryPage(1);
  }

  async changeHistoryPage(delta: number): Promise<void> {
    if (this.store.history.loading()) {
      return;
    }

    const next = this.historyPage() + delta;

    if (
      next < 1
      || (
        delta > 0
        && !this.store.history.data()?.hasNextPage
      )
    ) {
      return;
    }

    await this.loadHistoryPage(next);
  }

  async loadHistoryPage(page: number): Promise<void> {
    if (
      this.destroyed
      || !this.auth.isAuthenticated()
      || !Number.isSafeInteger(page)
      || page < 1
      || this.store.history.loading()
    ) {
      return;
    }

    const generation = this.auth.generation();
    const revision = ++this.statisticsRevision;
    const outcome = this.historyOutcome();

    const result = await this.store.loadHistory({
      page,
      pageSize: 10,
      ...(outcome === null ? {} : { outcome }),
    });

    if (
      result
      && !this.destroyed
      && generation === this.auth.generation()
      && revision === this.statisticsRevision
      && outcome === this.historyOutcome()
    ) {
      this.historyPage.set(result.page);
    }
  }

  private scheduleStatisticsRefresh(
    session: PracticeSessionResponse,
  ): void {
    if (
      this.destroyed
      || !this.auth.isAuthenticated()
    ) {
      return;
    }

    const key = [
      session.sessionId,
      session.status,
      session.solvedCount,
      session.perfectCount,
      session.skippedCount,
      session.revealedCount,
    ].join(':');

    if (this.statisticsKey === key) {
      return;
    }

    this.statisticsKey = key;

    if (this.statisticsTimer !== null) {
      clearTimeout(this.statisticsTimer);
    }

    const generation = this.auth.generation();

    this.statisticsTimer = setTimeout(() => {
      this.statisticsTimer = null;

      if (
        this.destroyed
        || generation !== this.auth.generation()
      ) {
        return;
      }

      void this.refreshPersonalData();
    }, 750);
  }

  private async initialize(generation: number): Promise<void> {
    await this.restoreActiveSession();

    if (
      this.destroyed
      || generation !== this.auth.generation()
    ) {
      return;
    }

    await Promise.all([
      this.store.loadThemes(),
      this.refreshPersonalData(),
    ]);

    if (
      this.destroyed
      || generation !== this.auth.generation()
    ) {
      return;
    }

    if (!this.active() && this.store.themes.data() !== null) {
      this.selectedThemes.update(themes =>
        themes.filter(theme =>
          this.availableThemes().includes(theme),
        ),
      );
    }
  }

  private isCurrent(
    revision: number,
    generation: number,
  ): boolean {
    return !this.destroyed
      && revision === this.revision
      && generation === this.auth.generation();
  }
}
