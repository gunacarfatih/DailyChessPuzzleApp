import { TranslocoPipe } from '@jsverse/transloco';
import { RouterLink } from '@angular/router';
import { BonusAvailability } from '../../../core/services/bonus-availability';
import {
  Component,
  computed,
  DestroyRef,
  effect,
  inject,
  signal,
  viewChild,
  untracked,
} from '@angular/core';

import { Chessboard } from '../../../shared/components/chessboard/chessboard';
import { PuzzleSessionStore } from '../../../core/services/puzzle-session-store';
import { AuthSessionStore } from '../../../core/services/auth-session-store';

import {
  buildMoveAnimation,
  buildRejectedMoveAnimation,
} from '../../../core/chess/puzzle-animation';

@Component({
  selector: 'app-daily',
  standalone: true,
  imports: [TranslocoPipe, Chessboard, RouterLink],
  providers: [PuzzleSessionStore, BonusAvailability],
  templateUrl: './daily.html',
  styleUrl: './daily.scss',
})
export class Daily {
  readonly game = inject(PuzzleSessionStore);
  readonly bonus = inject(BonusAvailability);
  readonly auth = inject(AuthSessionStore);

  private readonly destroyRef = inject(DestroyRef);
  private readonly board = viewChild(Chessboard);

  readonly animating = signal(false);

  private readonly animationFen = signal<string | null>(null);

  readonly displayedFen = computed(() =>
    this.animationFen() ?? this.game.currentFen(),
  );

  readonly canInteract = computed(() =>
    !this.animating() && this.game.canMove(),
  );

  readonly canRequestHint = computed(() =>
    !this.animating() && this.game.canUseHint(),
  );

  private destroyed = false;

  private readonly now = signal(Date.now());
  private readonly finishedAt = signal<number | null>(null);

  private feedbackTimer: ReturnType<typeof setTimeout> | null = null;

  readonly elapsedSeconds = computed(() => {
    const startedAt = this.game.startedAtUtc();

    if (!startedAt) {
      return 0;
    }

    const end = this.finishedAt() ?? this.now();

    return Math.max(
      0,
      Math.floor((end - Date.parse(startedAt)) / 1000),
    );
  });

  readonly elapsedTime = computed(() => {
    const seconds = this.elapsedSeconds();

    return [
      Math.floor(seconds / 60),
      seconds % 60,
    ].map(value => String(value).padStart(2, '0')).join(':');
  });

  readonly displayedScore = computed(() => {
    const score =
      this.game.finalScore() ??
      this.game.remainingScore();

    return score === null
      ? '—'
      : Math.round(score).toString();
  });

  readonly isFinished = computed(() =>
    ['solved', 'depleted', 'completed'].includes(
      this.game.phase(),
    ),
  );

  readonly showSuccess = computed(() =>
    !this.animating() &&
    this.game.phase() === 'solved' &&
    this.game.feedback() === 'solved' &&
    this.game.finalScore() !== null,
  );

  readonly canReset = computed(() => {
    const session = this.game.session();

    return (
      !this.animating() &&
      session !== null &&
      !this.game.busy() &&
      this.game.state().pendingOperation === null &&
      (
        !this.auth.isAuthenticated() ||
        this.game.today()?.hasRecordedAttempt === true ||
        session.isCompleted
      )
    );
  });

  readonly difficulty = computed(() => {
    const value = this.game.today()?.difficulty;

    switch (value?.toLowerCase()) {
      case 'easy':
        return 'webEasy';
      case 'medium':
        return 'webMedium';
      case 'hard':
        return 'webHard';
      case 'expert':
        return 'Uzman';
      default:
        return value ?? '—';
    }
  });

  readonly turnText = computed(() =>
    this.game.playerColor() === 'b'
      ? 'webPlayingBlack'
      : 'webPlayingWhite',
  );

  readonly feedbackText = computed(() => {
    switch (this.game.feedback()) {
      case 'correct':
        return 'webCorrectMove';
      case 'wrong':
        return 'webWrongMove';
      case 'hint':
        return 'webHintShown';
      case 'solved':
        return 'webPuzzleSolved';
      case 'depleted':
        return 'webScoreDepletedUpper';
      default:
        return '';
    }
  });

  constructor() {
    effect(() => {
      const authenticated = this.auth.isAuthenticated();
      const generation = this.auth.generation();
      const finished = this.isFinished();
      const animating = this.animating();

      untracked(() => {
        if (generation !== this.auth.generation()) {
          return;
        }

        if (authenticated && finished && !animating) {
          void this.bonus.refresh();
        } else {
          this.bonus.clear();
        }
      });
    });

    const timer = setInterval(() => {
      this.now.set(Date.now());
    }, 250);

    effect(() => {
      const finished = this.isFinished();

      if (finished) {
        this.finishedAt.set(Date.now());
      } else {
        this.finishedAt.set(null);
      }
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
      clearInterval(timer);

      if (this.feedbackTimer !== null) {
        clearTimeout(this.feedbackTimer);
      }
    });
  }

  start(): void {
    this.now.set(Date.now());
    void this.game.load();
  }

  async submitMove(uci: string): Promise<void> {
    const previous = this.game.session();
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
      this.game.session()?.sessionId === previous.sessionId;

    try {
      await this.game.submitMove(uci);

      if (!isCurrent()) {
        return;
      }

      const current = this.game.session();

      if (!current || this.game.phase() === 'error') {
        return;
      }

      let frames: readonly string[] = [];

      if (current.wrongMoves > previous.wrongMoves) {
        frames = buildRejectedMoveAnimation(initialFen, uci);
      } else {
        const moves = current.playedMoves.slice(
          previous.playedMoves.length,
        );

        frames = buildMoveAnimation(initialFen, moves);

        if (
          frames.length > 0 &&
          frames[frames.length - 1] !== this.game.currentFen()
        ) {
          frames = [];
        }
      }

      // Release the presentation snapshot before the renderer
      // synchronizes back to the authoritative server position.
      const animation = this.board()?.animatePositions(
        frames,
        isCurrent,
      );

      this.animationFen.set(null);

      await animation;
    } finally {
      if (!this.destroyed) {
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

  reset(): void {
    if (this.canReset()) {
      void this.game.reset();
    }
  }

  retry(): void {
    if (this.animating()) {
      return;
    }
    if (this.game.canRetry()) {
      void this.game.retryPending();
      return;
    }

    if (this.game.session()) {
      void this.game.recoverSession();
      return;
    }

    void this.game.load();
  }
}