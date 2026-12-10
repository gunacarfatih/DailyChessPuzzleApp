import { bonusErrorMessage } from '../models/bonus-error-message';
import {
  computed,
  DestroyRef,
  effect,
  inject,
  Injectable,
  signal,
  untracked,
} from '@angular/core';

import { firstValueFrom } from 'rxjs';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { BonusApi } from './bonus-api';
import { AuthSessionStore } from './auth-session-store';
import { ChessEngine } from '../chess/chess-engine';
import { ApiError } from '../models/api-error';

import {
  BONUS_DURATION_SECONDS,
  BonusPuzzleResponse,
  BonusPuzzleSubmitResponse,
  restoreBonusPosition,
} from '../models/bonus-response';

import {
  BonusOperation,
  createBonusMoveOperation,
  createBonusHintOperation,
} from '../models/bonus-request';

import {
  canRetryPuzzleOperation,
} from '../models/puzzle-error-message';

export type BonusPhase =
  | 'idle'
  | 'guest'
  | 'loading'
  | 'locked'
  | 'available'
  | 'starting'
  | 'ready'
  | 'moving'
  | 'hinting'
  | 'saving'
  | 'awaitingSubmission'
  | 'completed'
  | 'expired'
  | 'depleted'
  | 'error';

export type BonusFeedback =
  | 'none'
  | 'correct'
  | 'wrong'
  | 'hint'
  | 'solved'
  | 'expired'
  | 'depleted';

interface BonusState {
  readonly phase: BonusPhase;
  readonly puzzle: BonusPuzzleResponse | null;
  readonly result: BonusPuzzleSubmitResponse | null;
  readonly pendingOperation: BonusOperation | null;
  readonly error: ApiError | null;
  readonly feedback: BonusFeedback;
  readonly hintVisible: boolean;
  readonly deadline: number | null;
  readonly needsSubmission: boolean;
}

function initialState(): BonusState {
  return {
    phase: 'idle',
    puzzle: null,
    result: null,
    pendingOperation: null,
    error: null,
    feedback: 'none',
    hintVisible: false,
    deadline: null,
    needsSubmission: false,
  };
}

@Injectable()
export class BonusSessionStore {
  private readonly api = inject(BonusApi);
  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private readonly internalState = signal(initialState());
  private readonly ownerGeneration = signal(this.auth.generation());
  private readonly now = signal(performance.now());

  private requestGeneration = 0;
  private destroyed = false;

  readonly state = computed(() =>
    this.ownerGeneration() === this.auth.generation()
      ? this.internalState()
      : initialState(),
  );

  readonly phase = computed(() => this.state().phase);
  readonly puzzle = computed(() => this.state().puzzle);
  readonly result = computed(() => this.state().result);
  readonly feedback = computed(() => this.state().feedback);

  readonly errorMessage = computed(() =>
    bonusErrorMessage(this.state().error),
  );

  readonly currentFen = computed(() => {
    const puzzle = this.puzzle();

    return puzzle ? restoreBonusPosition(puzzle) : null;
  });

  readonly lastMove = computed(() => {
    const moves = this.puzzle()?.playedMoves;
    return moves?.length ? moves[moves.length - 1] : null;
  });

  readonly hintMove = computed(() => {
    const puzzle = this.puzzle();

    if (
      !this.state().hintVisible ||
      !puzzle?.hintFromSquare ||
      !puzzle.hintToSquare
    ) {
      return null;
    }

    return puzzle.hintFromSquare + puzzle.hintToSquare;
  });

  readonly playerColor = computed(() => {
    const fen = this.puzzle()?.fen;

    if (!fen) {
      return null;
    }

    try {
      return new ChessEngine(fen).turn === 'w' ? 'b' : 'w';
    } catch {
      return null;
    }
  });

  readonly isFlipped = computed(() =>
    this.playerColor() === 'b',
  );

  readonly remainingSeconds = computed(() => {
    const state = this.state();

    if (
      state.needsSubmission ||
      ['completed', 'expired', 'depleted'].includes(state.phase)
    ) {
      return 0;
    }

    if (state.deadline === null) {
      return BONUS_DURATION_SECONDS;
    }

    return Math.max(
      0,
      Math.min(
        BONUS_DURATION_SECONDS,
        Math.ceil((state.deadline - this.now()) / 1000),
      ),
    );
  });

  readonly remainingTime = computed(() => {
    const seconds = this.remainingSeconds();

    const minutes = Math.floor(seconds / 60)
      .toString()
      .padStart(2, '0');

    const remainder = (seconds % 60)
      .toString()
      .padStart(2, '0');

    return `${minutes}:${remainder}`;
  });

  readonly wrongMoves = computed(() =>
    this.puzzle()?.wrongMoves ?? 0,
  );

  readonly hintCount = computed(() =>
    this.puzzle()?.hintCount ?? 0,
  );

  readonly remainingScore = computed(() =>
    this.puzzle()?.remainingScore ?? null,
  );

  readonly finalScore = computed(() =>
    this.result()?.score ?? this.puzzle()?.score ?? null,
  );

  readonly busy = computed(() =>
    [
      'loading',
      'starting',
      'moving',
      'hinting',
      'saving',
    ].includes(this.phase()),
  );

  readonly canStart = computed(() =>
    this.auth.isAuthenticated() &&
    this.phase() === 'available' &&
    this.puzzle()?.isEligible === true,
  );

  readonly canMove = computed(() =>
    this.auth.isAuthenticated() &&
    this.phase() === 'ready' &&
    this.currentFen() !== null &&
    this.remainingSeconds() > 0 &&
    this.state().pendingOperation === null,
  );

  readonly canUseHint = computed(() =>
    this.canMove() &&
    this.puzzle()?.canUseHint === true,
  );

  readonly canRetry = computed(() =>
    !this.busy() &&
    this.state().pendingOperation !== null &&
    this.state().error !== null,
  );

  readonly canRetrySubmission = computed(() =>
    !this.busy() &&
    this.state().needsSubmission &&
    this.phase() === 'error',
  );

  constructor() {
    const timer = setInterval(() => {
      this.now.set(performance.now());
    }, 250);

    effect(() => {
      const generation = this.auth.generation();

      if (this.ownerGeneration() !== generation) {
        this.requestGeneration++;
        this.internalState.set(initialState());
        this.ownerGeneration.set(generation);
      }
    });

    effect(() => {
      if (
        this.phase() === 'ready' &&
        this.remainingSeconds() === 0
      ) {
        untracked(() => {
          this.patch({
            phase: 'awaitingSubmission',
            needsSubmission: true,
            hintVisible: false,
            feedback: 'expired',
          });

          void this.finalize();
        });
      }
    });

    this.destroyRef.onDestroy(() => {
      clearInterval(timer);
      this.destroyed = true;
      this.requestGeneration++;
    });
  }

  async load(): Promise<void> {
    if (
      this.destroyed ||
      this.busy() ||
      this.state().pendingOperation ||
      this.state().needsSubmission
    ) {
      return;
    }

    const generation = this.beginRequest();

    this.internalState.set({
      ...initialState(),
      phase: this.auth.isAuthenticated() ? 'loading' : 'guest',
    });

    if (!this.auth.isAuthenticated()) {
      return;
    }

    try {
      const response = await firstValueFrom(
        this.api.getStatus().pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.isCurrent(generation)) {
        return;
      }

      this.acceptStatus(response);

      if (this.state().needsSubmission) {
        await this.finalize();
      }
    } catch (error) {
      this.handleError(generation, error);
    }
  }

  async start(): Promise<void> {
    if (!this.canStart()) {
      return;
    }

    const generation = this.beginRequest();

    this.patch({
      phase: 'starting',
      error: null,
    });

    try {
      const response = await firstValueFrom(
        this.api.start().pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.isCurrent(generation)) {
        return;
      }

      this.acceptStatus(response);

      if (this.state().needsSubmission) {
        await this.finalize();
      }
    } catch (error) {
      this.handleError(generation, error);
    }
  }

  async submitMove(uci: string): Promise<void> {
    const puzzle = this.puzzle();
    const fen = this.currentFen();

    if (!this.canMove() || !puzzle || !fen) {
      return;
    }

    if (!new ChessEngine(fen).isLegalMove(uci)) {
      return;
    }

    await this.executeOperation(
      createBonusMoveOperation(
        puzzle.currentMoveIndex,
        uci,
      ),
    );
  }

  async useHint(): Promise<void> {
    const puzzle = this.puzzle();

    if (!this.canUseHint() || !puzzle) {
      return;
    }

    await this.executeOperation(
      createBonusHintOperation(puzzle.currentMoveIndex),
    );
  }

  async retryPending(): Promise<void> {
    const operation = this.state().pendingOperation;

    if (!operation || !this.canRetry()) {
      return;
    }

    await this.executeOperation(operation);
  }

  async finalize(): Promise<void> {
    if (
      this.destroyed ||
      this.busy() ||
      !this.auth.isAuthenticated() ||
      !this.state().needsSubmission ||
      this.state().pendingOperation
    ) {
      return;
    }

    const generation = this.beginRequest();
    const timedOut = this.feedback() === 'expired';
    const solvedHere = this.feedback() === 'solved';

    this.patch({
      phase: 'saving',
      error: null,
      hintVisible: false,
    });

    try {
      const result = await firstValueFrom(
        this.api.submit().pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.isCurrent(generation)) {
        return;
      }

      if (!result.isCompleted && !result.isScoreDepleted) {
        throw this.invalidResponse();
      }

      const puzzle = this.puzzle();

      this.patch({
        puzzle: puzzle
          ? this.freezePuzzle({
              ...puzzle,
              isCompleted: true,
              isExpired: timedOut && result.score === 0 &&
                !result.isScoreDepleted,
              isScoreDepleted: result.isScoreDepleted,
              remainingSeconds: 0,
              remainingScore: result.score,
              score: result.score,
              canUseHint: false,
              hintFromSquare: null,
              hintToSquare: null,
              hintSquare: null,
            })
          : null,
        result,
        needsSubmission: false,
        deadline: null,
        phase: result.isScoreDepleted
          ? 'depleted'
          : timedOut && result.score === 0
            ? 'expired'
            : 'completed',
        feedback: result.isScoreDepleted
          ? 'depleted'
          : timedOut && result.score === 0
            ? 'expired'
            : solvedHere
              ? 'solved'
              : 'none',
      });
    } catch (error) {
      if (!this.isCurrent(generation)) {
        return;
      }

      const normalized = ApiError.fromUnknown(error);

      if (normalized.errorCode === 'BONUS_NOT_SOLVED') {
        this.patch({
          needsSubmission: false,
          phase: 'error',
          error: normalized,
        });

        await this.load();
        return;
      }

      this.patch({
        phase: 'error',
        error: normalized,
        needsSubmission: true,
      });
    }
  }

  clearHint(): void {
    this.patch({ hintVisible: false });
  }

  clearFeedback(): void {
    if (this.phase() === 'ready') {
      this.patch({ feedback: 'none' });
    }
  }

  clear(): void {
    this.requestGeneration++;
    this.ownerGeneration.set(this.auth.generation());
    this.internalState.set(initialState());
  }

  private async executeOperation(
    operation: BonusOperation,
  ): Promise<void> {
    const previous = this.puzzle();

    if (
      !previous ||
      this.busy() ||
      !this.auth.isAuthenticated() ||
      previous.currentMoveIndex !==
        operation.request.expectedMoveIndex
    ) {
      return;
    }

    const generation = this.beginRequest();

    this.patch({
      phase: operation.type === 'move' ? 'moving' : 'hinting',
      pendingOperation: operation,
      error: null,
      feedback: 'none',
      hintVisible: false,
    });

    try {
      const request = operation.type === 'move'
        ? this.api.submitMove(operation.request)
        : this.api.useHint(operation.request);

      const response = await firstValueFrom(
        request.pipe(takeUntilDestroyed(this.destroyRef)),
      );

      if (!this.isCurrent(generation)) {
        return;
      }

      if (
        response.puzzleId !== previous.puzzleId ||
        response.currentMoveIndex < previous.currentMoveIndex ||
        response.wrongMoves < previous.wrongMoves ||
        response.hintCount < previous.hintCount ||
        !previous.playedMoves.every(
          (move, index) => response.playedMoves[index] === move,
        )
      ) {
        throw this.invalidResponse();
      }

      const expired =
        response.isCompleted &&
        !response.isSolved &&
        !response.isScoreDepleted;
      const depleted = response.isScoreDepleted;

      const solved =
        !expired &&
        !depleted &&
        response.isSolved;

      const updated: BonusPuzzleResponse = {
        ...previous,
        fen: response.fen,
        playedMoves: response.playedMoves,
        currentMoveIndex: response.currentMoveIndex,
        wrongMoves: response.wrongMoves,
        usedHint: response.usedHint,
        hintCount: response.hintCount,
        canUseHint: response.canUseHint,
        isScoreDepleted: depleted,
        isExpired: expired,
        hintFromSquare: response.hintFromSquare,
        hintToSquare: response.hintToSquare,
        hintSquare: response.hintSquare,
        remainingScore: response.remainingScore,
        remainingSeconds: response.remainingSeconds,
        score: response.score,
      };

      const feedback: BonusFeedback = depleted
        ? 'depleted'
        : expired
          ? 'expired'
          : solved
            ? 'solved'
            : operation.type === 'hint'
              ? 'hint'
              : response.wrongMoves > previous.wrongMoves
                ? 'wrong'
                : response.currentMoveIndex > previous.currentMoveIndex
                  ? 'correct'
                  : 'none';

      const needsSubmission = solved || expired || depleted;

      this.patch({
        puzzle: this.freezePuzzle(updated),
        pendingOperation: null,
        error: null,
        feedback,
        needsSubmission,
        phase: needsSubmission
          ? 'awaitingSubmission'
          : 'ready',
        hintVisible:
          !needsSubmission &&
          !!response.hintFromSquare &&
          !!response.hintToSquare,
        deadline: needsSubmission
          ? null
          : this.calculateDeadline(
              updated,
              this.state().deadline,
            ),
      });

      if (needsSubmission) {
        await this.finalize();
      }
    } catch (error) {
      if (!this.isCurrent(generation)) {
        return;
      }

      const normalized = ApiError.fromUnknown(error);

      if (
        normalized.errorCode === 'BONUS_TIME_EXPIRED' ||
        normalized.errorCode === 'BONUS_ALREADY_COMPLETED'
      ) {
        this.patch({
          pendingOperation: null,
          phase: 'error',
          error: normalized,
        });

        await this.load();
        return;
      }

      this.patch({
        phase: 'error',
        error: normalized,
        pendingOperation: canRetryPuzzleOperation(normalized)
          ? operation
          : null,
      });
    }
  }

  private acceptStatus(puzzle: BonusPuzzleResponse): void {
    let phase: BonusPhase;
    let needsSubmission = false;

    if (!puzzle.isEligible) {
      phase = 'locked';
    } else if (puzzle.isScoreDepleted && puzzle.isCompleted) {
      phase = 'depleted';
    } else if (puzzle.isCompleted) {
      phase = puzzle.isExpired ? 'expired' : 'completed';
    } else if (
      puzzle.isExpired ||
      puzzle.isScoreDepleted ||
      puzzle.completedAtUtc !== null
    ) {
      phase = 'awaitingSubmission';
      needsSubmission = true;
    } else if (!puzzle.startedAtUtc) {
      phase = 'available';
    } else {
      phase = 'ready';
    }

    this.patch({
      puzzle: this.freezePuzzle(puzzle),
      phase,
      needsSubmission,
      pendingOperation: null,
      error: null,
      feedback: puzzle.isScoreDepleted
        ? 'depleted'
        : puzzle.isExpired
          ? 'expired'
          : 'none',
      hintVisible:
        phase === 'ready' &&
        !!puzzle.hintFromSquare &&
        !!puzzle.hintToSquare,
      deadline: phase === 'ready'
        ? this.calculateDeadline(puzzle, null)
        : null,
    });
  }

  private calculateDeadline(
    puzzle: BonusPuzzleResponse,
    previous: number | null,
  ): number {
    const now = performance.now();

    this.now.set(now);

    if (puzzle.remainingSeconds !== null) {
      const deadline =
        now + puzzle.remainingSeconds * 1000;

      return previous === null
        ? deadline
        : Math.min(previous, deadline);
    }

    if (previous !== null) {
      return previous;
    }

    const started = puzzle.startedAtUtc
      ? Date.parse(puzzle.startedAtUtc)
      : Date.now();

    const remaining = Math.max(
      0,
      Math.min(
        BONUS_DURATION_SECONDS * 1000,
        started + BONUS_DURATION_SECONDS * 1000 - Date.now(),
      ),
    );

    return now + remaining;
  }

  private freezePuzzle(
    puzzle: BonusPuzzleResponse,
  ): BonusPuzzleResponse {
    return Object.freeze({
      ...puzzle,
      playedMoves: Object.freeze([...puzzle.playedMoves]),
    });
  }

  private invalidResponse(): ApiError {
    return new ApiError(
      'invalidResponse',
      null,
      'INVALID_BONUS_RESPONSE',
    );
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

  private patch(changes: Partial<BonusState>): void {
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