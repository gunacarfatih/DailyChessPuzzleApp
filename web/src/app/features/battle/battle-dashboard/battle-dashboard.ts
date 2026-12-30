import { injectFeatureLocale } from '../../../core/i18n/feature-locale-signal';
import {
  ChangeDetectionStrategy,
  Component,
  DestroyRef,
  computed,
  effect,
  untracked,
  inject,
  signal,
  viewChild,
} from '@angular/core';

import { DatePipe, DecimalPipe } from '@angular/common';
import { TranslocoPipe, TranslocoService } from '@jsverse/transloco';
import { Chess } from 'chess.js';
import { firstValueFrom } from 'rxjs';
import { FriendshipApi } from '../../../core/services/friendship-api';
import type { SocialUser } from '../../../core/models/friendship';
import { Chessboard } from '../../../shared/components/chessboard/chessboard';
import { buildMoveAnimation, buildRejectedMoveAnimation } from '../../../core/chess/puzzle-animation';

import {
  BattleMatchType,
  BattleOutcome,
  BattleInvitationStatus,
} from '../../../core/models/battle';

import type {
  BattleInvitationDto,
} from '../../../core/models/battle';

import { BattleStore } from '../../../core/services/battle-store';
import { BattleRealtime } from '../../../core/services/battle-realtime';
import { AuthSessionStore } from '../../../core/services/auth-session-store';

import type {
  BattleDuration,
} from '../../../core/models/battle';

type BattleSnapshot = {
  matchId: string;
  player: { actionVersion: number };
  puzzle: { position: number } | null;
  isCorrect?: boolean | null;
  puzzleSolved?: boolean;
};

export function localBattleResult(move: BattleSnapshot | null, current: BattleSnapshot | null) {
  if (!move || move.matchId !== current?.matchId ||
      move.player.actionVersion !== current.player.actionVersion ||
      move.puzzle?.position !== current.puzzle?.position) return null;
  return move.puzzleSolved ? 'correct' : move.isCorrect === false ? 'wrong' : null;
}

@Component({
  selector: 'app-battle-dashboard',
  standalone: true,
  imports: [DatePipe, DecimalPipe, Chessboard, TranslocoPipe],
  templateUrl: './battle-dashboard.html',
  styleUrl: './battle-dashboard.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class BattleDashboard {
  readonly w117Locale = injectFeatureLocale();

  readonly store = inject(BattleStore);
  private readonly transloco = inject(TranslocoService);

  private readonly realtime = inject(BattleRealtime);
  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  readonly duration = signal<BattleDuration>(180);
  readonly initializing = signal(true);
  readonly feedback = signal('');
  readonly tab = signal<'play' | 'invitations' | 'statistics' | 'history'>('play');

  readonly durations: readonly BattleDuration[] = [
    180,
    300,
  ];

  private destroyed = false;
  private readonly board = viewChild(Chessboard);
  private readonly animationSnapshot = signal<{
    fen: string;
    flipped: boolean;
    lastMove: string | null;
    matchId: string;
  } | null>(null);
  private readonly activeAnimation = computed(() => {
    const snapshot = this.animationSnapshot();
    return snapshot?.matchId === this.store.matchId() ? snapshot : null;
  });

  readonly now = signal(Date.now());
  readonly serverOffset = signal(0);
  readonly gameplayFeedback = signal('');
  readonly invitationUsername = signal('');
  readonly invitationPublicId = signal('');

  private readonly friendshipApi = inject(FriendshipApi);

  readonly invitationQuery = signal('');
  readonly invitationUsers = signal<SocialUser[]>([]);
  readonly invitationSearchLoading = signal(false);
  readonly invitationSearchError = signal('');
  readonly invitationSelectedUser = signal<SocialUser | null>(null);
  readonly invitationSearchPage = signal(0);
  readonly invitationSearchHasNext = signal(false);

  private invitationSearchRevision = 0;
  private submittedInvitationQuery = '';
  readonly invitationType = signal<BattleMatchType>(
    BattleMatchType.Friendly,
  );

  readonly matchType = BattleMatchType;
  readonly historyOutcome = BattleOutcome;
  readonly invitationStatus = BattleInvitationStatus;

  private clockTimer: ReturnType<typeof setInterval> | null = null;
  private refreshTimer: ReturnType<typeof setInterval> | null = null;
  private refreshingMatch = false;

  private ratingPollKey: string | null = null;
  private ratingPollStartedAt = 0;
  private readonly ratingPollTimeoutMs = 60_000;

  private shouldPollFinalRating(): boolean {
    const session = this.store.session();

    if (
      !session
      || !this.store.completed()
      || session.type === BattleMatchType.Friendly
      || session.outcome === BattleOutcome.Cancelled
      || session.isRatingFinalized === true
    ) {
      this.ratingPollKey = null;
      this.ratingPollStartedAt = 0;
      return false;
    }

    const key = `${this.auth.generation()}:${session.matchId}`;

    if (this.ratingPollKey !== key) {
      this.ratingPollKey = key;
      this.ratingPollStartedAt = Date.now();
    }

    return Date.now() - this.ratingPollStartedAt
      < this.ratingPollTimeoutMs;
  }
  private readyMatchId: string | null = null;
  private lastFeedbackVersion = -1;

  readonly remainingSeconds = computed(() => {
    const deadline = this.store.deadlineUtc();

    if (!deadline) {
      return this.store.session()?.durationSeconds ?? this.duration();
    }

    const timestamp = Date.parse(deadline);

    if (!Number.isFinite(timestamp)) {
      return 0;
    }

    return Math.max(
      0,
      Math.ceil(
        (timestamp - this.now() - this.serverOffset()) / 1000,
      ),
    );
  });

  readonly remainingLabel = computed(() => {
    const seconds = this.remainingSeconds();

    return `${Math.floor(seconds / 60)}:${String(
      seconds % 60,
    ).padStart(2, '0')}`;
  });

  readonly reconnectSeconds = computed(() => {
    const deadline = this.store.reconnectDeadlineUtc();

    if (!deadline) {
      return null;
    }

    const timestamp = Date.parse(deadline);

    return Number.isFinite(timestamp)
      ? Math.max(
          0,
          Math.ceil(
            (timestamp - this.now() - this.serverOffset()) / 1000,
          ),
        )
      : null;
  });

  private readonly authoritativeBoardFen = computed(() => {
    const puzzle = this.store.puzzle();

    if (!puzzle) {
      return null;
    }

    try {
      const chess = new Chess(puzzle.fen);

      for (const move of puzzle.playedMoves) {
        chess.move({
          from: move.slice(0, 2),
          to: move.slice(2, 4),
          promotion: move.length === 5
            ? move.slice(4)
            : undefined,
        });
      }

      return chess.fen();
    } catch {
      return null;
    }
  });

  readonly boardFen = computed(() => this.activeAnimation()?.fen ?? this.authoritativeBoardFen());

  readonly boardTurn = computed<'w' | 'b' | null>(() => {
    const fen = this.boardFen();

    if (!fen) {
      return null;
    }

    try {
      return new Chess(fen).turn();
    } catch {
      return null;
    }
  });

  readonly boardFlipped = computed(() => {
    const snapshot = this.activeAnimation();
    if (snapshot) return snapshot.flipped;
    const puzzle = this.store.puzzle();

    if (!puzzle) {
      return false;
    }

    try {
      const chess = new Chess(puzzle.fen);
      return chess.turn() === 'b';
    } catch {
      return false;
    }
  });

  readonly boardLastMove = computed(() => {
    const snapshot = this.activeAnimation();
    if (snapshot) return snapshot.lastMove;
    const moves = this.store.puzzle()?.playedMoves ?? [];

    return moves.length > 0
      ? moves[moves.length - 1]
      : null;
  });

  readonly boardInteractive = computed(() =>
    !this.animationSnapshot()
    && this.store.canMove()
    && !this.initializing()
    && this.remainingSeconds() > 0
    && this.boardFen() !== null,
  );

  readonly resultLabel = computed(() => {
    switch (this.store.outcome()) {
      case BattleOutcome.Win:
        return 'webBattleWin';
      case BattleOutcome.Loss:
        return 'webBattleLoss';
      case BattleOutcome.Draw:
        return 'webBattleDraw';
      case BattleOutcome.Cancelled:
        return 'webBattleCancelled';
      default:
        return 'webBattleCompleted';
    }
  });

  readonly profile = this.store.profile.data;

  readonly hasMatch = computed(() =>
    this.store.waiting() || this.store.active(),
  );

  readonly locked = computed(() =>
    this.initializing()
    || this.store.busy()
    || this.store.recovering()
    || this.store.loadingQueue()
    || !!this.store.pending(),
  );

  constructor() {
    this.clockTimer = setInterval(
      () => this.now.set(Date.now()),
      250,
    );

    this.refreshTimer = setInterval(
      () => void this.pollMatch(),
      5000,
    );

    effect(() => {
      const session = this.store.session();

      untracked(() => {
        if (!session) {
          this.readyMatchId = null;
          this.lastFeedbackVersion = -1;
          this.gameplayFeedback.set('');
          return;
        }

        const serverTime = Date.parse(session.serverTimeUtc);

        if (Number.isFinite(serverTime)) {
          this.serverOffset.set(serverTime - Date.now());
        }

        if (this.store.waiting() || this.store.active()) {
          this.tab.set('play');
        }

        if (session.version !== this.lastFeedbackVersion) {
          this.lastFeedbackVersion = session.version;

          if (session.isCorrect === false) {
            this.gameplayFeedback.set('wrongMove');
          } else if (session.puzzleSolved) {
            this.gameplayFeedback.set('practicePuzzleSolved');
          } else if (session.isCorrect === true) {
            this.gameplayFeedback.set('webBattleCorrectMove');
          }
        }
      });
    });

    const onVisible = () => {
      if (document.visibilityState === 'visible') {
        void this.pollMatch();
      }
    };

    document.addEventListener('visibilitychange', onVisible);
    window.addEventListener('online', onVisible);

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.invitationSearchRevision++;

      if (this.clockTimer !== null) {
        clearInterval(this.clockTimer);
      }

      if (this.refreshTimer !== null) {
        clearInterval(this.refreshTimer);
      }

      document.removeEventListener('visibilitychange', onVisible);
      window.removeEventListener('online', onVisible);

      void this.realtime.stop();
    });

    void this.initialize();
  }

  private current(generation: number): boolean {
    return !this.destroyed
      && this.auth.isAuthenticated()
      && this.auth.generation() === generation;
  }

  private async initialize(): Promise<void> {
    const generation = this.auth.generation();

    this.initializing.set(true);
    this.feedback.set('');

    try {
      await this.store.restorePendingOperation();

      if (!this.current(generation)) {
        return;
      }

      if (!this.store.pending()) {
        await this.store.refreshMatchmaking();
      }

      if (!this.current(generation)) {
        return;
      }

      await Promise.all([
        this.store.loadProfile(),
        this.store.loadHistory(),
        this.store.loadIncomingInvitations(),
        this.store.loadOutgoingInvitations(),
      ]);

      if (!this.current(generation)) {
        return;
      }

      await this.realtime.start();

      if (!this.current(generation)) {
        await this.realtime.stop();
      }
    } catch {
      if (this.current(generation)) {
        this.feedback.set(
          'webBattleLoadFailed',
        );
      }
    } finally {
      if (this.current(generation)) {
        this.initializing.set(false);
      }
    }
  }

  selectDuration(duration: BattleDuration): void {
    if (
      this.locked()
      || this.store.queued()
      || this.hasMatch()
    ) {
      return;
    }

    this.duration.set(duration);
  }

  async joinQueue(): Promise<void> {
    if (this.locked() || !this.store.canJoinQueue()) {
      return;
    }

    const generation = this.auth.generation();

    this.feedback.set('');

    await this.store.joinQueue(this.duration());

    if (!this.current(generation)) {
      return;
    }

    if (this.store.error()) {
      this.feedback.set('webBattleQueueFailed');
      return;
    }

    await this.store.refreshMatchmaking();
  }

  async cancelQueue(): Promise<void> {
    if (this.locked() || !this.store.queued()) {
      return;
    }

    await this.store.cancelQueue();
  }

  async refresh(): Promise<void> {
    if (this.locked()) {
      return;
    }

    await this.initialize();
  }

  async retryPending(): Promise<void> {
    if (!this.store.canRetry()) {
      return;
    }

    await this.store.retryPending();
  }

  private async pollMatch(): Promise<void> {
    if (
      this.destroyed
      || !this.auth.isAuthenticated()
      || this.locked()
      || this.refreshingMatch
      || document.visibilityState !== 'visible'
    ) {
      return;
    }

    const awaitingRating = this.shouldPollFinalRating();

    if (
      !this.hasMatch()
      && !this.store.queued()
      && !awaitingRating
    ) {
      return;
    }

    this.refreshingMatch = true;

    try {
      if (this.hasMatch() || awaitingRating) {
        await this.store.refreshMatch();
      } else {
        await this.store.refreshMatchmaking();
      }
    } finally {
      this.refreshingMatch = false;
    }
  }

  async ready(): Promise<void> {
    const matchId = this.store.matchId();

    if (
      !matchId
      || !this.store.canReady()
      || this.readyMatchId === matchId
    ) {
      return;
    }

    const generation = this.auth.generation();

    this.readyMatchId = matchId;
    this.feedback.set('');

    const result = await this.store.ready();

    if (!this.current(generation)) {
      return;
    }

    if (!result) {
      this.readyMatchId = null;
      this.feedback.set('webBattleReadyFailed');
    }
  }

  readonly boardResult = computed(() =>
    localBattleResult(this.store.localMove(), this.store.session()),
  );

  async submitMove(move: string): Promise<void> {
    const before = this.store.session();
    const fen = this.boardFen();
    if (!this.boardInteractive() || !before?.puzzle || !fen) return;

    const owner = this.auth.generation();
    const snapshot = {
      fen,
      flipped: this.boardFlipped(),
      lastMove: this.boardLastMove(),
      matchId: before.matchId,
    };
    this.animationSnapshot.set(snapshot);
    this.gameplayFeedback.set('');

    try {
      const result = await this.store.submitMove(move);
      if (!result) return;

      const current = () =>
        !this.destroyed && this.auth.generation() === owner &&
        this.store.matchId() === before.matchId &&
        this.store.player()?.actionVersion === result.player.actionVersion &&
        this.animationSnapshot() === snapshot;

      if (!current()) return;
      let frames: readonly string[] = [];
      if (result.isCorrect === false) {
        frames = buildRejectedMoveAnimation(fen, move);
      } else if (result.isCorrect === true) {
        const samePuzzle = result.puzzle?.position === before.puzzle.position;
        const moves = samePuzzle
          ? result.puzzle!.playedMoves.slice(before.puzzle.playedMoves.length)
          : [move, ...(result.opponentMove ? [result.opponentMove] : [])];
        frames = buildMoveAnimation(fen, moves);
        if (samePuzzle && frames.at(-1) !== this.authoritativeBoardFen()) frames = [];
      }

      // Retain the original board and orientation while animating; then render the server snapshot.
      await this.board()?.animatePositions(frames, current, () => {
        if (current()) this.animationSnapshot.set(null);
      });
    } finally {
      if (this.animationSnapshot() === snapshot) this.animationSnapshot.set(null);
    }
  }

  async skipPuzzle(): Promise<void> {
    if (
      !this.boardInteractive()
      || !this.store.canSkip()
    ) {
      return;
    }

    if (!window.confirm(this.transloco.translate('webBattleConfirmSkip'))) {
      return;
    }

    this.gameplayFeedback.set('');

    await this.store.skip();
  }

  async forfeit(): Promise<void> {
    if (!this.store.canForfeit()) {
      return;
    }

    if (!window.confirm(this.transloco.translate('webBattleConfirmForfeit'))) {
      return;
    }

    await this.store.forfeit();
  }

  newMatch(): void {
    if (this.store.resetMatch()) {
      this.readyMatchId = null;
      this.lastFeedbackVersion = -1;
      this.gameplayFeedback.set('');
      this.feedback.set('');
      this.tab.set('play');
    }
  }

  updateInvitationQuery(event: Event): void {
    this.invitationSearchRevision++;
    this.invitationQuery.set(
      (event.target as HTMLInputElement).value,
    );
    this.invitationSearchLoading.set(false);
    this.invitationSearchError.set('');
    this.invitationUsers.set([]);
    this.invitationSearchPage.set(0);
    this.invitationSearchHasNext.set(false);
    this.clearInvitationSelection();
  }

  clearInvitationSelection(): void {
    this.invitationSelectedUser.set(null);
    this.invitationUsername.set('');
    this.invitationPublicId.set('');
  }

  selectInvitationUser(user: SocialUser): void {
    if (this.locked() || this.hasMatch() || this.store.queued()) {
      return;
    }

    this.invitationSelectedUser.set(user);
    this.invitationUsername.set(user.username);
    this.invitationPublicId.set(user.publicId);
  }

  async searchInvitationUsers(
    loadMore = false,
  ): Promise<void> {
    if (
      this.destroyed
      || !this.auth.isAuthenticated()
      || this.invitationSearchLoading()
    ) {
      return;
    }

    const query = this.invitationQuery().trim();

    if (query.length < 2 || query.length > 100) {
      this.invitationSearchError.set(
        'webBattleSearchLength',
      );
      return;
    }

    if (
      loadMore
      && (
        !this.invitationSearchHasNext()
        || this.submittedInvitationQuery !== query
      )
    ) {
      return;
    }

    const page = loadMore
      ? this.invitationSearchPage() + 1
      : 1;

    const generation = this.auth.generation();
    const revision = ++this.invitationSearchRevision;

    const current = () =>
      this.current(generation)
      && revision === this.invitationSearchRevision;

    this.invitationSearchLoading.set(true);
    this.invitationSearchError.set('');

    if (!loadMore) {
      this.invitationUsers.set([]);
      this.invitationSearchPage.set(0);
      this.invitationSearchHasNext.set(false);
      this.clearInvitationSelection();
    }

    try {
      const result = await firstValueFrom(
        this.friendshipApi.searchUsers({
          query,
          page,
          pageSize: 20,
        }),
      );

      if (!current()) {
        return;
      }

      if (result.page !== page) {
        throw new Error('INVALID_SEARCH_PAGE');
      }

      const users = new Map<string, SocialUser>();

      if (loadMore) {
        for (const user of this.invitationUsers()) {
          users.set(user.publicId, user);
        }
      }

      for (const user of result.items) {
        users.set(user.publicId, user);
      }

      this.invitationUsers.set([...users.values()]);
      this.invitationSearchPage.set(page);
      this.invitationSearchHasNext.set(result.hasNextPage);
      this.submittedInvitationQuery = query;
    } catch {
      if (current()) {
        this.invitationSearchError.set(
          'webBattleSearchFailed',
        );
      }
    } finally {
      if (current()) {
        this.invitationSearchLoading.set(false);
      }
    }
  }

  updateInvitationUsername(event: Event): void {
    this.invitationUsername.set(
      (event.target as HTMLInputElement).value,
    );
  }

  updateInvitationPublicId(event: Event): void {
    this.invitationPublicId.set(
      (event.target as HTMLInputElement).value,
    );
  }

  updateInvitationType(event: Event): void {
    const value = Number(
      (event.target as HTMLSelectElement).value,
    );

    if (
      value === BattleMatchType.Friendly
      || value === BattleMatchType.RankedFriendly
    ) {
      this.invitationType.set(value);
    }
  }

  async sendInvitation(event: Event): Promise<void> {
    event.preventDefault();

    if (
      this.locked()
      || this.hasMatch()
      || this.store.queued()
    ) {
      return;
    }

    const username = this.invitationUsername().trim();
    const publicId = this.invitationPublicId().trim();

    if (
      !username
      || !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(publicId)
    ) {
      this.feedback.set(
        'webBattleInvalidTarget',
      );
      return;
    }

    const generation = this.auth.generation();

    this.feedback.set('');

    const result = await this.store.sendInvitation({
      target: {
        username,
        publicId,
      },
      invitation: {
        username,
        publicId,
        durationSeconds: this.duration(),
        matchType: this.invitationType(),
      },
    });

    if (!this.current(generation)) {
      return;
    }

    if (result) {
      this.clearInvitationSelection();
      this.invitationQuery.set('');
      this.invitationUsers.set([]);
      this.invitationSearchPage.set(0);
      this.invitationSearchHasNext.set(false);
      this.invitationSearchRevision++;
      this.invitationSearchLoading.set(false);
      this.feedback.set('webBattleInvitationSent');
      await this.store.loadOutgoingInvitations();
    } else {
      this.feedback.set('webMsgInviteSendFailed');
    }
  }

  async acceptInvitation(
    item: BattleInvitationDto,
  ): Promise<void> {
    if (
      this.locked()
      || this.hasMatch()
      || this.store.queued()
      || item.status !== BattleInvitationStatus.Pending
      || Date.parse(item.expiresAtUtc) <= Date.now()
    ) {
      return;
    }

    const generation = this.auth.generation();

    const result = await this.store.acceptInvitation(
      item.invitationId,
    );

    if (!this.current(generation)) {
      return;
    }

    if (result) {
      this.tab.set('play');
      await this.store.refreshMatchmaking();
    }
  }

  async rejectInvitation(
    item: BattleInvitationDto,
  ): Promise<void> {
    if (
      this.locked()
      || item.status !== BattleInvitationStatus.Pending
    ) {
      return;
    }

    await this.store.rejectInvitation(item.invitationId);
  }

  async cancelInvitation(
    item: BattleInvitationDto,
  ): Promise<void> {
    if (
      this.locked()
      || item.status !== BattleInvitationStatus.Pending
    ) {
      return;
    }

    await this.store.cancelInvitation(item.invitationId);
  }

  async changeTab(
    tab: 'play' | 'invitations' | 'statistics' | 'history',
  ): Promise<void> {
    this.tab.set(tab);

    if (tab !== 'invitations') {
      this.invitationSearchRevision++;
      this.invitationSearchLoading.set(false);
    }

    if (tab === 'invitations') {
      await Promise.all([
        this.store.loadIncomingInvitations(),
        this.store.loadOutgoingInvitations(),
      ]);
    }

    if (tab === 'history') {
      await this.store.loadHistory();
    }
  }
}
