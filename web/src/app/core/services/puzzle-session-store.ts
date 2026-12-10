import {
  computed,
  DestroyRef,
  effect,
  inject,
  Injectable,
  signal,
} from '@angular/core';

import {
  firstValueFrom,
} from 'rxjs';

import {
  takeUntilDestroyed,
} from '@angular/core/rxjs-interop';

import { PuzzleApi } from './puzzle-api';
import { AuthSessionStore } from './auth-session-store';

import { ApiError } from '../models/api-error';
import { ChessEngine } from '../chess/chess-engine';

import {
  DailyPuzzleSession,
  restorePuzzlePosition,
} from '../models/puzzle-response';

import {
  PuzzleOperation,
  createMoveOperation,
  createHintOperation,
} from '../models/puzzle-operation';

import {
  PuzzleState,
  PuzzleFeedback,
  createInitialPuzzleState,
  resolvePuzzlePhase,
} from '../models/puzzle-state';

import {
  puzzleErrorMessage,
  canRetryPuzzleOperation,
} from '../models/puzzle-error-message';

@Injectable()
export class PuzzleSessionStore {
  private readonly api = inject(PuzzleApi);
  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private readonly internalState =
    signal<PuzzleState>(createInitialPuzzleState());

  private readonly ownerGeneration =
    signal(this.auth.generation());

  private requestGeneration = 0;
  private destroyed = false;

  readonly state = computed(() =>
    this.ownerGeneration() === this.auth.generation()
      ? this.internalState()
      : createInitialPuzzleState(),
  );

  readonly phase = computed(() => this.state().phase);
  readonly today = computed(() => this.state().today);
  readonly session = computed(() => this.state().session);
  readonly feedback = computed(() => this.state().feedback);

  readonly errorMessage = computed(() =>
    puzzleErrorMessage(this.state().error),
  );

  readonly currentFen = computed(() => {
    const session = this.session();

    return session
      ? restorePuzzlePosition(session)
      : null;
  });

  readonly lastMove = computed(() => {
    const moves = this.session()?.playedMoves;

    return moves?.length
      ? moves[moves.length - 1]
      : null;
  });

  readonly hintMove = computed(() => {
    const state = this.state();
    const session = state.session;

    if (
      !state.hintVisible ||
      !session?.hintFromSquare ||
      !session.hintToSquare
    ) {
      return null;
    }

    return session.hintFromSquare + session.hintToSquare;
  });

  readonly wrongMoves = computed(() =>
    this.session()?.wrongMoves ?? 0,
  );

  readonly hintCount = computed(() =>
    this.session()?.hintCount ?? 0,
  );

  readonly usedHint = computed(() =>
    this.session()?.usedHint ?? false,
  );

  readonly remainingScore = computed(() =>
    this.session()?.remainingScore ?? null,
  );

  readonly finalScore = computed(() =>
    this.session()?.score ?? null,
  );

  readonly startedAtUtc = computed(() =>
    this.session()?.startedAtUtc ?? null,
  );

  readonly playerColor = computed(() => {
    const fen = this.session()?.fen;

    if (!fen) {
      return null;
    }

    try {
      const initialTurn = new ChessEngine(fen).turn;

      return initialTurn === 'w' ? 'b' : 'w';
    } catch {
      return null;
    }
  });

  readonly isFlipped = computed(() =>
    this.playerColor() === 'b',
  );

  readonly busy = computed(() =>
    [
      'loading',
      'submitting',
      'requestingHint',
      'resetting',
      'recovering',
    ].includes(this.phase()),
  );

  readonly canMove = computed(() =>
    this.phase() === 'ready' &&
    this.session() !== null &&
    this.currentFen() !== null &&
    this.state().pendingOperation === null,
  );

  readonly canUseHint = computed(() =>
    this.canMove() &&
    this.session()?.canUseHint === true,
  );

  readonly canRetry = computed(() => {
    const state = this.state();

    return (
      !this.busy() &&
      state.pendingOperation !== null &&
      state.error !== null &&
      canRetryPuzzleOperation(state.error)
    );
  });

  constructor() {
    effect(() => {
      const generation = this.auth.generation();

      if (this.ownerGeneration() !== generation) {
        this.requestGeneration++;
        this.internalState.set(createInitialPuzzleState());
        this.ownerGeneration.set(generation);
      }
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.requestGeneration++;
    });
  }

  async load(): Promise<void> {
    if (
      this.destroyed ||
      this.busy() ||
      this.state().pendingOperation !== null
    ) {
      return;
    }

    const generation = this.beginRequest();

    this.internalState.set({
      ...createInitialPuzzleState(),
      phase: 'loading',
    });

    try {
      const today = await firstValueFrom(
        this.api.getToday().pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.isCurrent(generation)) {
        return;
      }

      this.patch({ today });

      const cleanPractice =
        !this.auth.isAuthenticated() ||
        today.hasRecordedAttempt;

      if (
        cleanPractice &&
        today.resettableSessionId !== null
      ) {
        await firstValueFrom(
          this.api.resetSession(today.resettableSessionId).pipe(
            takeUntilDestroyed(this.destroyRef),
          ),
        );

        if (!this.isCurrent(generation)) {
          return;
        }
      }

      const session = await firstValueFrom(
        this.api.startSession(cleanPractice).pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.isCurrent(generation)) {
        return;
      }

      if (session.puzzleId !== today.id) {
        throw new ApiError(
          'invalidResponse',
          null,
          'INVALID_PUZZLE_RESPONSE',
        );
      }

      this.acceptSession(session);
    } catch (error) {
      this.handleError(generation, error);
    }
  }

  async submitMove(uci: string): Promise<void> {
    if (!this.canMove()) {
      return;
    }

    const session = this.session();
    const fen = this.currentFen();

    if (!session || !fen) {
      return;
    }

    const engine = new ChessEngine(fen);

    if (!engine.isLegalMove(uci)) {
      return;
    }

    await this.executeOperation(
      createMoveOperation(session, uci),
    );
  }

  async useHint(): Promise<void> {
    const session = this.session();

    if (!session || !this.canUseHint()) {
      return;
    }

    await this.executeOperation(
      createHintOperation(session),
    );
  }

  async retryPending(): Promise<void> {
    const operation = this.state().pendingOperation;

    if (!operation || !this.canRetry()) {
      return;
    }

    await this.executeOperation(operation);
  }

  async recoverSession(): Promise<void> {
    const session = this.session();

    if (
      !session ||
      this.busy() ||
      this.state().pendingOperation !== null
    ) {
      return;
    }

    const generation = this.beginRequest();

    this.patch({
      phase: 'recovering',
      error: null,
      feedback: 'none',
    });

    try {
      const response = await firstValueFrom(
        this.api.getSessionStatus(session.sessionId).pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.isCurrent(generation)) {
        return;
      }

      if (response.puzzleId !== session.puzzleId) {
        throw new ApiError(
          'invalidResponse',
          null,
          'INVALID_PUZZLE_RESPONSE',
        );
      }

      this.acceptSession(response);
    } catch (error) {
      this.handleError(generation, error);
    }
  }

  async reset(): Promise<void> {
    const session = this.session();
    const today = this.today();

    if (
      !session ||
      !today ||
      this.busy() ||
      this.state().pendingOperation !== null
    ) {
      return;
    }

    const canReset =
      !this.auth.isAuthenticated() ||
      today.hasRecordedAttempt ||
      session.isCompleted;

    if (!canReset) {
      return;
    }

    const generation = this.beginRequest();

    this.patch({
      phase: 'resetting',
      error: null,
      feedback: 'none',
      hintVisible: false,
    });

    try {
      await firstValueFrom(
        this.api.resetSession(session.sessionId).pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.isCurrent(generation)) {
        return;
      }

      this.internalState.set(createInitialPuzzleState());

      await this.load();
    } catch (error) {
      this.handleError(generation, error);
    }
  }

  clearHint(): void {
    this.patch({ hintVisible: false });
  }

  clearFeedback(): void {
    this.patch({ feedback: 'none' });
  }

  clear(): void {
    this.requestGeneration++;
    this.ownerGeneration.set(this.auth.generation());
    this.internalState.set(createInitialPuzzleState());
  }

  private async executeOperation(
    operation: PuzzleOperation,
  ): Promise<void> {
    const previous = this.session();

    if (
      !previous ||
      this.busy() ||
      operation.request.sessionId !== previous.sessionId ||
      operation.request.expectedMoveIndex !== previous.currentMoveIndex
    ) {
      return;
    }

    const generation = this.beginRequest();

    this.patch({
      phase: operation.type === 'move'
        ? 'submitting'
        : 'requestingHint',
      pendingOperation: operation,
      feedback: 'none',
      error: null,
      hintVisible: false,
    });

    try {
      const request = operation.type === 'move'
        ? this.api.submitMove(operation.request)
        : this.api.useHint(operation.request);

      const response = await firstValueFrom(
        request.pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.isCurrent(generation)) {
        return;
      }

      if (
        response.puzzleId !== previous.puzzleId ||
        response.sessionId !== previous.sessionId ||
        response.currentMoveIndex < previous.currentMoveIndex ||
        response.wrongMoves < previous.wrongMoves ||
        response.hintCount < previous.hintCount
      ) {
        throw new ApiError(
          'invalidResponse',
          null,
          'INVALID_PUZZLE_RESPONSE',
        );
      }

      const feedback = this.resolveFeedback(
        operation,
        previous,
        response,
      );

      this.acceptSession(response, feedback);
    } catch (error) {
      if (!this.isCurrent(generation)) {
        return;
      }

      const normalized = ApiError.fromUnknown(error);

      this.patch({
        phase: 'error',
        error: normalized,
        pendingOperation: canRetryPuzzleOperation(normalized)
          ? operation
          : null,
      });
    }
  }

  private resolveFeedback(
    operation: PuzzleOperation,
    previous: DailyPuzzleSession,
    response: DailyPuzzleSession,
  ): PuzzleFeedback {
    if (response.isScoreDepleted) {
      return 'depleted';
    }

    if (response.isSolved) {
      return 'solved';
    }

    if (operation.type === 'hint') {
      return 'hint';
    }

    if (response.wrongMoves > previous.wrongMoves) {
      return 'wrong';
    }

    if (
      response.currentMoveIndex >
      previous.currentMoveIndex
    ) {
      return 'correct';
    }

    return 'none';
  }

  private acceptSession(
    session: DailyPuzzleSession,
    feedback: PuzzleFeedback = 'none',
  ): void {
    this.patch({
      session: Object.freeze({
        ...session,
        playedMoves: Object.freeze([...session.playedMoves]),
      }),
      phase: resolvePuzzlePhase(session),
      pendingOperation: null,
      error: null,
      feedback,
      hintVisible:
        !session.isCompleted &&
        !!session.hintFromSquare &&
        !!session.hintToSquare,
    });
  }

  private beginRequest(): number {
    this.ownerGeneration.set(this.auth.generation());

    return ++this.requestGeneration;
  }

  private isCurrent(generation: number): boolean {
    return (
      !this.destroyed &&
      generation === this.requestGeneration &&
      this.ownerGeneration() === this.auth.generation()
    );
  }

  private handleError(
    generation: number,
    error: unknown,
  ): void {
    if (!this.isCurrent(generation)) {
      return;
    }

    this.patch({
      phase: 'error',
      error: ApiError.fromUnknown(error),
    });
  }

  private patch(
    changes: Partial<PuzzleState>,
  ): void {
    if (
      this.destroyed ||
      this.ownerGeneration() !== this.auth.generation()
    ) {
      return;
    }

    this.internalState.update(state => ({
      ...state,
      ...changes,
    }));
  }
}