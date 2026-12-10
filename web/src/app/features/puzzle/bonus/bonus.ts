import { TranslocoPipe } from '@jsverse/transloco';
import {
  Component,
  computed,
  DestroyRef,
  effect,
  inject,
  signal,
  untracked,
  viewChild,
} from '@angular/core';

import { RouterLink } from '@angular/router';

import { Chessboard } from '../../../shared/components/chessboard/chessboard';

import { BonusSessionStore } from '../../../core/services/bonus-session-store';
import { AuthSessionStore } from '../../../core/services/auth-session-store';

import {
  buildMoveAnimation,
  buildRejectedMoveAnimation,
} from '../../../core/chess/puzzle-animation';

@Component({
  selector: 'app-bonus',
  standalone: true,
  imports: [TranslocoPipe, Chessboard, RouterLink],
  providers: [BonusSessionStore],
  templateUrl: './bonus.html',
  styleUrl: './bonus.scss',
})
export class Bonus {
  readonly game = inject(BonusSessionStore);
  readonly auth = inject(AuthSessionStore);

  private readonly destroyRef = inject(DestroyRef);
  private readonly board = viewChild(Chessboard);

  readonly animating = signal(false);

  private readonly animationFen = signal<string | null>(null);

  private destroyed = false;
  private feedbackTimer: ReturnType<typeof setTimeout> | null = null;

  readonly displayedFen = computed(() =>
    this.animationFen() ?? this.game.currentFen(),
  );

  readonly canInteract = computed(() =>
    !this.animating() && this.game.canMove(),
  );

  readonly canRequestHint = computed(() =>
    !this.animating() && this.game.canUseHint(),
  );

  readonly displayedScore = computed(() => {
    const score =
      this.game.finalScore() ?? this.game.remainingScore();

    return score === null ? '—' : Math.round(score);
  });

  readonly timeProgress = computed(() =>
    Math.max(
      0,
      Math.min(100, this.game.remainingSeconds() / 300 * 100),
    ),
  );

  readonly timeWarning = computed(() =>
    this.game.remainingSeconds() <= 60,
  );

  readonly timeCritical = computed(() =>
    this.game.remainingSeconds() <= 15,
  );

  readonly isFinished = computed(() =>
    ['completed', 'expired', 'depleted'].includes(
      this.game.phase(),
    ),
  );

  readonly showSuccess = computed(() =>
    !this.animating() &&
    this.game.phase() === 'completed' &&
    this.game.feedback() === 'solved' &&
    this.game.result() !== null &&
    this.game.currentFen() !== null &&
    this.game.finalScore() !== null,
  );

  readonly turnText = computed(() => {
    const color = this.game.playerColor();

    return color === 'w'
      ? 'webPlayingWhite'
      : color === 'b'
        ? 'webPlayingBlack'
        : 'Bonus bulmaca';
  });

  readonly feedbackText = computed(() => {
    switch (this.game.feedback()) {
      case 'correct':
        return 'webCorrectMove';

      case 'wrong':
        return 'webWrongMove';

      case 'hint':
        return 'webShowingHint';

      case 'solved':
        return 'webCongratulationsUpper';

      case 'expired':
        return 'webTimeExpiredUpper';

      case 'depleted':
        return 'webScoreDepletedUpper';

      default:
        return '';
    }
  });

  constructor() {
    effect(() => {
      this.auth.generation();

      untracked(() => {
        this.animationFen.set(null);
        this.animating.set(false);
        this.game.clear();

        void this.game.load();
      });
    });

    effect(() => {
      const feedback = this.game.feedback();

      if (this.feedbackTimer !== null) {
        clearTimeout(this.feedbackTimer);
        this.feedbackTimer = null;
      }

      if (feedback === 'wrong' || feedback === 'correct') {
        this.feedbackTimer = setTimeout(() => {
          this.game.clearFeedback();
        }, 1000);
      }
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;

      if (this.feedbackTimer !== null) {
        clearTimeout(this.feedbackTimer);
      }
    });
  }

  start(): void {
    if (!this.animating() && this.game.canStart()) {
      void this.game.start();
    }
  }

  async submitMove(uci: string): Promise<void> {
    const previous = this.game.puzzle();
    const initialFen = this.game.currentFen();

    if (!this.canInteract() || !previous || !initialFen) {
      return;
    }

    const owner = this.auth.generation();

    this.animationFen.set(initialFen);
    this.animating.set(true);

    const isCurrent = (): boolean =>
      !this.destroyed &&
      this.auth.generation() === owner &&
      this.game.puzzle()?.puzzleId === previous.puzzleId &&
      this.game.puzzle()?.startedAtUtc === previous.startedAtUtc;

    try {
      await this.game.submitMove(uci);

      if (!isCurrent()) {
        return;
      }

      const current = this.game.puzzle();

      if (!current || this.game.phase() === 'error') {
        return;
      }

      let frames: readonly string[] = [];

      if (current.wrongMoves > previous.wrongMoves) {
        frames = buildRejectedMoveAnimation(
          initialFen,
          uci,
        );
      } else {
        frames = buildMoveAnimation(
          initialFen,
          current.playedMoves.slice(
            previous.playedMoves.length,
          ),
        );

        if (
          frames.length > 0 &&
          frames[frames.length - 1] !== this.game.currentFen()
        ) {
          frames = [];
        }
      }

      const animation = this.board()?.animatePositions(
        frames,
        isCurrent,
      );

      this.animationFen.set(null);

      await animation;
    } finally {
      if (
        !this.destroyed &&
        this.auth.generation() === owner
      ) {
        this.animationFen.set(null);
        this.animating.set(false);
      }
    }
  }

  useHint(): void {
    if (this.canRequestHint()) {
      void this.game.useHint();
    }
  }

  clearHint(): void {
    this.game.clearHint();
  }

  retry(): void {
    if (this.animating() || this.game.busy()) {
      return;
    }

    if (this.game.canRetry()) {
      void this.game.retryPending();
      return;
    }

    if (this.game.canRetrySubmission()) {
      void this.game.finalize();
      return;
    }

    void this.game.load();
  }
}