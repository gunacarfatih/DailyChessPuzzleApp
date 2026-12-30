import { injectFeatureLocale } from '../../../core/i18n/feature-locale-signal';
import { featureErrorTranslationKey } from '../../../core/i18n/feature-error-localization';
import { TranslocoPipe } from '@jsverse/transloco';
import {
  ChangeDetectionStrategy,
  Component,
  DestroyRef,
  ElementRef,
  computed,
  effect,
  inject,
  signal,
  untracked,
  viewChild,
} from '@angular/core';

import { DatePipe, DecimalPipe } from '@angular/common';

import { RushStore } from '../../../core/services/rush-store';
import { ClientId } from '../../../core/services/client-id';
import { isGuid } from '../../../core/models/feature-validation';
import { AuthSessionStore } from '../../../core/services/auth-session-store';
import { RushLeaderboardRealtime } from '../../../core/services/rush-leaderboard-realtime';

import { ChessEngine } from '../../../core/chess/chess-engine';
import { Chessboard } from '../../../shared/components/chessboard/chessboard';

import type {
  RushDuration,
  RushSessionResponse,
} from '../../../core/models/rush';

type RushPeriod =
  | 'daily'
  | 'weekly'
  | 'monthly'
  | 'alltime';

@Component({
  selector: 'app-rush-dashboard',
  standalone: true,
  imports: [TranslocoPipe, Chessboard, DatePipe, DecimalPipe],
  templateUrl: './rush-dashboard.html',
  styleUrl: './rush-dashboard.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class RushDashboard {
  readonly w117Locale = injectFeatureLocale();

  readonly w117ErrorKey = featureErrorTranslationKey;

  readonly store = inject(RushStore);
  readonly auth = inject(AuthSessionStore);

  private readonly live = inject(RushLeaderboardRealtime);
  private readonly clientId = inject(ClientId);

  readonly restoringSession = signal(false);
  readonly recoveryRequired = signal(false);

  private readonly clockOffsetMs = signal(0);

  private orientationPuzzleKey: string | null = null;
  private clockSampleKey: string | null = null;
  private readonly destroyRef = inject(DestroyRef);
  private readonly board = viewChild(Chessboard);

  readonly durations: readonly RushDuration[] = [180, 300];

  readonly periods: readonly {
    value: RushPeriod;
    label: string;
  }[] = [
    { value: 'daily', label: 'webGameDaily' },
    { value: 'weekly', label: 'webGameWeekly' },
    { value: 'monthly', label: 'webGameMonthly' },
    { value: 'alltime', label: 'webGameAllTime' },
  ];

  readonly selectedDuration = signal<RushDuration>(180);
  readonly period = signal<RushPeriod>('alltime');

  readonly now = signal(Date.now());
  readonly working = signal(false);
  readonly feedback = signal('');
  readonly feedbackKind = signal<'neutral' | 'correct' | 'wrong'>(
    'neutral',
  );

  readonly historyPage = signal(1);

  private readonly displayedFen = signal<string | null>(null);
  readonly boardLastMove = signal<string | null>(null);
  private readonly orientation = signal(false);

  private destroyed = false;
  private actionRevision = 0;
  private expiredSessionId: string | null = null;
  private expirationRetryAt = 0;

  private feedbackTimer:
    ReturnType<typeof setTimeout> | null = null;

  private completedSessionId: string | null = null;

  readonly session = this.store.session;
  readonly puzzle = this.store.puzzle;

  readonly active = computed(() =>
    this.session()?.status === 1,
  );

  readonly finished = computed(() =>
    this.session() !== null && !this.active(),
  );

  readonly maximumWrongMoves = computed(() =>
    this.store.maximumWrongMoves()
    ?? (
      (this.session()?.durationSeconds ?? this.selectedDuration())
      === 300 ? 5 : 3
    ),
  );

  readonly remainingWrongMoves = computed(() =>
    Math.max(
      0,
      this.maximumWrongMoves() - this.store.wrongMoves(),
    ),
  );

  readonly remainingSeconds = computed(() => {
    const deadline = this.store.deadlineUtc();

    if (!deadline) {
      return this.selectedDuration();
    }

    const timestamp = Date.parse(deadline);

    if (!Number.isFinite(timestamp)) {
      return 0;
    }

    return Math.max(
      0,
      Math.ceil(
        (timestamp - this.now() - this.clockOffsetMs()) / 1000,
      ),
    );
  });

  readonly timerText = computed(() => {
    const seconds = this.remainingSeconds();

    return `${Math.floor(seconds / 60)}:${
      String(seconds % 60).padStart(2, '0')
    }`;
  });

  readonly boardFen = computed(() =>
    this.displayedFen() ?? this.resolveFen(this.session()),
  );

  readonly flipped = this.orientation.asReadonly();

  readonly inputEnabled = computed(() =>
    this.active()
    && this.store.canMove()
    && !this.restoringSession()
    && !this.recoveryRequired()
    && !this.working()
    && this.remainingSeconds() > 0
    && this.boardFen() !== null,
  );

  readonly historyHasNext = computed(() => {
    const result = this.store.history.data();

    return result !== null
      && result.page * result.pageSize < result.totalCount;
  });

  private readonly leaveDialog = viewChild.required<ElementRef<HTMLDialogElement>>('leaveDialog');
  private leaving = false;

  async canLeave(): Promise<boolean> {
    if (this.leaving) return false;
    if (!this.active()) return !this.store.busy() && !this.restoringSession();
    const id = this.session()?.sessionId;
    const generation = this.auth.generation();
    const dialog = this.leaveDialog().nativeElement;
    this.leaving = true;
    try {
      dialog.returnValue = '';
      dialog.showModal();
      await new Promise<void>(resolve =>
        dialog.addEventListener('close', () => resolve(), { once: true }));
      if (dialog.returnValue !== 'leave' || this.destroyed ||
          generation !== this.auth.generation() || this.session()?.sessionId !== id) return false;
      if (!this.active()) return true;
      const result = await this.store.abandon();
      if (this.destroyed || generation !== this.auth.generation()) return false;
      if (!result || result.status === 1) {
        this.showFeedback('rushLeaveFailed', 'wrong');
        return false;
      }
      this.persistActiveSession(result);
      return true;
    } finally {
      this.leaving = false;
    }
  }

  constructor() {
    const beforeUnload = (event: BeforeUnloadEvent) => {
      if (!this.active()) return;
      event.preventDefault();
      event.returnValue = true;
    };
    window.addEventListener('beforeunload', beforeUnload);
    this.destroyRef.onDestroy(() => window.removeEventListener('beforeunload', beforeUnload));

    const timer = setInterval(() => {
      this.now.set(Date.now());
      void this.checkExpiration();
    }, 250);

    effect(() => {
      const generation = this.auth.generation();
      const duration = this.selectedDuration();
      const period = this.period();
      this.auth.isAuthenticated();

      untracked(() => {
        if (generation !== this.auth.generation()) {
          return;
        }

        this.live.open({
          durationSeconds: duration,
          period,
          limit: 50,
        });

      });
    });

    effect(() => {
      this.auth.generation();
      this.selectedDuration();

      const authenticated = this.auth.isAuthenticated();

      untracked(() => {
        this.historyPage.set(1);

        this.store.stats.reset();
        this.store.history.reset();

        if (authenticated) {
          void this.refreshPersonalData();
        }
      });
    });

    effect(() => {
      const session = this.session();
      const working = this.working();

      untracked(() => {
        if (session) {
          this.persistActiveSession(session);
          this.synchronizeClock(session);
        }

        if (!working) {
          this.synchronizeBoard(session);
        }

        if (
          session
          && session.status !== 1
          && this.completedSessionId !== session.sessionId
        ) {
          this.completedSessionId = session.sessionId;

          this.live.refresh();
          void this.refreshPersonalData();
        }
      });
    });

    effect(() => {
      this.auth.generation();

      untracked(() => {
        this.actionRevision++;
        this.working.set(false);
        this.displayedFen.set(null);
        this.boardLastMove.set(null);
        this.feedback.set('');
        this.expiredSessionId = null;
        this.expirationRetryAt = 0;

        this.orientationPuzzleKey = null;
        this.clockSampleKey = null;
        this.clockOffsetMs.set(0);
        this.completedSessionId = null;

        this.restoringSession.set(false);
        this.recoveryRequired.set(false);

        if (this.feedbackTimer !== null) {
          clearTimeout(this.feedbackTimer);
          this.feedbackTimer = null;
        }

        void this.restoreActiveSession();
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.actionRevision++;

      clearInterval(timer);

      if (this.feedbackTimer !== null) {
        clearTimeout(this.feedbackTimer);
      }

      this.live.close();
    });
  }

  selectDuration(duration: RushDuration): void {
    if (
      this.active()
      || this.working()
      || this.store.busy()
      || this.store.pending()
    ) {
      return;
    }

    this.selectedDuration.set(duration);
  }

  selectPeriod(period: RushPeriod): void {
    this.period.set(period);
  }

  async startGame(): Promise<void> {
    if (
      this.restoringSession()
      || this.recoveryRequired()
      || this.active()
      || this.working()
      || this.store.busy()
      || this.store.pending()
    ) {
      return;
    }

    const revision = ++this.actionRevision;
    const generation = this.auth.generation();

    this.working.set(true);
    this.feedback.set('');
    this.expiredSessionId = null;
    this.expirationRetryAt = 0;
    this.completedSessionId = null;

    try {
      if (this.session() && !this.store.resetGame()) {
        return;
      }

      this.displayedFen.set(null);
      this.boardLastMove.set(null);
      this.orientationPuzzleKey = null;
      this.clockSampleKey = null;
      this.clockOffsetMs.set(0);

      const result = await this.store.start(
        this.selectedDuration(),
      );

      if (!this.isCurrent(revision, generation)) {
        return;
      }

      this.now.set(Date.now());
      this.synchronizeBoard(result);

      if (!result) {
        this.showFeedback('webRushStartFailed', 'wrong');
      }
    } finally {
      if (this.isCurrent(revision, generation)) {
        this.working.set(false);
      }
    }
  }

  async submitMove(move: string): Promise<void> {
    if (!this.inputEnabled()) {
      return;
    }

    const before = this.session();
    const fen = this.boardFen();

    if (!before || !fen || !ChessEngine.isValidFen(fen)) {
      return;
    }

    const engine = new ChessEngine(fen);
    const preview = engine.preview(move);

    if (!preview) {
      return;
    }

    const revision = ++this.actionRevision;
    const generation = this.auth.generation();

    const current = () =>
      this.isCurrent(revision, generation);

    this.working.set(true);

    try {
      // The server remains authoritative.
      const result = await this.store.submitMove(move);

      if (!current()) {
        return;
      }

      if (!result) {
        this.showFeedback(
          'webGameMoveRecovery',
          'wrong',
        );

        return;
      }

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
          () => this.synchronizeBoard(this.session()),
        );

        if (current()) {
          this.showFeedback(
            result.puzzleSolved
              ? 'webGamePuzzleSolved'
              : 'webGameCorrectMove',
            'correct',
          );
        }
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

  async recoverPending(): Promise<void> {
    if (
      this.working()
      || this.store.busy()
      || !this.store.pending()
    ) {
      return;
    }

    const revision = ++this.actionRevision;
    const generation = this.auth.generation();

    this.working.set(true);

    try {
      const id = this.store.pending()?.sessionId;
      await this.store.restorePendingOperation();
      if (id && this.isCurrent(revision, generation) && this.clearMissing(id)) return;

      if (this.isCurrent(revision, generation)) {
        this.synchronizeBoard(this.session());

        if (this.store.pending()) {
          this.showFeedback(
            'webGamePendingMove',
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

  async refreshSession(): Promise<void> {
    const session = this.session();

    if (this.store.pending()) {
      await this.recoverPending();
      return;
    }

    if (!session || this.working() || this.store.busy()) {
      return;
    }

    const revision = ++this.actionRevision;
    const generation = this.auth.generation();

    this.working.set(true);

    try {
      await this.store.recover(session.sessionId);
      if (this.isCurrent(revision, generation) && this.clearMissing(session.sessionId)) return;

      if (this.isCurrent(revision, generation)) {
        this.synchronizeBoard(this.session());
      }
    } finally {
      if (this.isCurrent(revision, generation)) {
        this.working.set(false);
      }
    }
  }

  async refreshPersonalData(): Promise<void> {
    if (!this.auth.isAuthenticated()) {
      return;
    }

    const duration = this.selectedDuration();

    await Promise.all([
      this.store.loadStats(duration),
      this.store.loadHistory({
        durationSeconds: duration,
        page: this.historyPage(),
        pageSize: 10,
      }),
    ]);
  }

  async changeHistoryPage(delta: number): Promise<void> {
    if (this.store.history.loading()) {
      return;
    }

    const next = this.historyPage() + delta;

    if (next < 1 || (delta > 0 && !this.historyHasNext())) {
      return;
    }

    const generation = this.auth.generation();
    const duration = this.selectedDuration();

    const result = await this.store.loadHistory({
      durationSeconds: duration,
      page: next,
      pageSize: 10,
    });

    if (
      result
      && !this.destroyed
      && generation === this.auth.generation()
      && duration === this.selectedDuration()
    ) {
      this.historyPage.set(next);
    }
  }

  refreshLeaderboard(): void {
    this.live.refresh();
  }

  private async checkExpiration(): Promise<void> {
    const session = this.session();

    if (
      !session
      || !this.active()
      || this.restoringSession()
      || this.recoveryRequired()
      || this.remainingSeconds() > 0
      || this.working()
      || this.store.busy()
      || this.store.pending()
      || this.expiredSessionId === session.sessionId
      || Date.now() < this.expirationRetryAt
    ) {
      return;
    }

    this.expiredSessionId = session.sessionId;

    await this.refreshSession();

    if (!this.destroyed && this.active()) {
      this.expiredSessionId = null;
      this.expirationRetryAt = Date.now() + 5000;
    }
  }

  private resolveFen(
    session: RushSessionResponse | null,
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
    session: RushSessionResponse | null,
  ): void {
    const fen = this.resolveFen(session);

    // Preserve the last displayed board when Rush finishes.
    if (session && session.status !== 1 && !fen) {
      return;
    }

    this.displayedFen.set(fen);
    const moves = session?.puzzle?.playedMoves ?? [];
    this.boardLastMove.set(fen && moves.length ? moves[moves.length - 1] : null);

    const puzzle = session?.puzzle;

    if (fen && session && puzzle) {
      const key = `${session.sessionId}:${puzzle.puzzleId}`;

      if (this.orientationPuzzleKey !== key) {
        this.orientationPuzzleKey = key;

        this.orientation.set(
          new ChessEngine(fen).turn === 'b',
        );
      }
    }
  }

  private activeSessionKey(): string {
    const owner = this.auth.isAuthenticated()
      ? `user:${this.auth.userId()}`
      : 'guest';

    return `checkrix-rush-active-v1:${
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
    session: RushSessionResponse,
  ): void {
    try {
      const key = this.activeSessionKey();

      if (session.status === 1) {
        sessionStorage.setItem(key, session.sessionId);
      } else if (
        sessionStorage.getItem(key) === session.sessionId
      ) {
        sessionStorage.removeItem(key);
      }
    } catch {
      // Gameplay remains available if storage is unavailable.
    }
  }

  private clearMissing(sessionId: string): boolean {
    if (!this.store.discardMissing(sessionId)) return false;
    try {
      if (this.readActiveSession() === sessionId) sessionStorage.removeItem(this.activeSessionKey());
    } catch {
      // Storage may be unavailable.
    }
    this.displayedFen.set(null);
    this.boardLastMove.set(null);
    this.recoveryRequired.set(false);
    return true;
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

    if (this.store.pendingSessionId()) {
      await this.recoverPending();
      return;
    }

    const existing = this.session();

    const sessionId =
      existing?.status === 1
        ? existing.sessionId
        : this.readActiveSession();

    if (!sessionId) {
      this.recoveryRequired.set(false);
      return;
    }

    const revision = ++this.actionRevision;
    const generation = this.auth.generation();

    this.restoringSession.set(true);
    this.recoveryRequired.set(false);

    try {
      const recovered = await this.store.recover(sessionId);

      if (!this.isCurrent(revision, generation)) {
        return;
      }

      if (recovered) {
        if (
          recovered.durationSeconds === 180
          || recovered.durationSeconds === 300
        ) {
          this.selectedDuration.set(recovered.durationSeconds);
        }

        this.synchronizeClock(recovered);
        this.synchronizeBoard(recovered);
        this.persistActiveSession(recovered);

        return;
      }

      if (this.clearMissing(sessionId)) return;
      this.recoveryRequired.set(true);

      this.showFeedback(
        'webGameRecoveryFailed',
        'wrong',
      );
    } finally {
      if (this.isCurrent(revision, generation)) {
        this.restoringSession.set(false);
      }
    }
  }

  private synchronizeClock(
    session: RushSessionResponse,
  ): void {
    const response = session as RushSessionResponse & {
      readonly serverTimeUtc?: string;
    };

    if (!response.serverTimeUtc) {
      return;
    }

    const key = `${
      session.sessionId
    }:${response.serverTimeUtc}`;

    if (this.clockSampleKey === key) {
      return;
    }

    const serverTime = Date.parse(response.serverTimeUtc);

    if (!Number.isFinite(serverTime)) {
      return;
    }

    this.clockSampleKey = key;
    this.clockOffsetMs.set(serverTime - Date.now());
    this.now.set(Date.now());
  }

  private isCurrent(
    revision: number,
    generation: number,
  ): boolean {
    return !this.destroyed
      && revision === this.actionRevision
      && generation === this.auth.generation();
  }

  private showFeedback(
    text: string,
    kind: 'neutral' | 'correct' | 'wrong',
  ): void {
    if (this.feedbackTimer !== null) {
      clearTimeout(this.feedbackTimer);
    }

    this.feedback.set(text);
    this.feedbackKind.set(kind);

    this.feedbackTimer = setTimeout(() => {
      if (!this.destroyed) {
        this.feedback.set('');
      }
    }, 1000);
  }
}
