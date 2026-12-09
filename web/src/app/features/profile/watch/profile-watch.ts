import { ChessContent } from '../../../core/i18n/chess-content';
import { Language } from '../../../core/i18n/language';
import { LocalizedText } from '../../../core/i18n/localized-text';
import { TranslocoPipe } from '@jsverse/transloco';
import {
  Component,
  DestroyRef,
  computed,
  effect,
  inject,
  input,
  output,
  signal,
  untracked,
} from '@angular/core';

import {
  Chessboard,
} from '../../../shared/components/chessboard/chessboard';

import {
  ProfileStore,
} from '../../../core/services/profile-store';

import {
  AuthSessionStore,
} from '../../../core/services/auth-session-store';

import {
  getProfileThemes,
} from '../../../core/models/profile-response';

import {
  formatProfileDate,
  profileErrorMessage,
} from '../profile-display';

import {
  buildWatchPositions,
} from './watch-positions';

type PlaybackSpeed = 0.5 | 1 | 1.5 | 2;

@Component({
  selector: 'app-profile-watch',
  imports: [ChessContent, LocalizedText, TranslocoPipe, Chessboard],
  templateUrl: './profile-watch.html',
  styleUrl: './profile-watch.scss',
  host: {
    '(document:visibilitychange)': 'onVisibilityChange()',
  },
})
export class ProfileWatch {
  readonly language = inject(Language);
  readonly attemptId = input.required<number>();
  readonly closed = output<void>();

  readonly store = inject(ProfileStore);

  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private timer: ReturnType<typeof setInterval> | null = null;

  readonly index = signal(0);
  readonly flipped = signal(false);
  readonly playing = signal(false);
  readonly speed = signal<PlaybackSpeed>(1);

  readonly speeds: readonly PlaybackSpeed[] = [
    0.5, 1, 1.5, 2,
  ];

  readonly data = computed(() => {
    const data = this.store.watch();

    return data?.id === this.attemptId()
      ? data
      : null;
  });

  readonly prepared = computed(() => {
    const data = this.data();

    if (!data) {
      return null;
    }

    try {
      return buildWatchPositions(data.fen, data.moves);
    } catch {
      return null;
    }
  });

  readonly fen = computed(() =>
    this.prepared()?.positions[this.index()] ?? null,
  );

  readonly moves = computed(() =>
    this.prepared()?.moves ?? [],
  );

  readonly moveCount = computed(() => this.moves().length);

  readonly currentMove = computed(() =>
    this.index() > 0
      ? this.moves()[this.index() - 1] ?? null
      : null,
  );

  readonly finished = computed(() =>
    this.moveCount() > 0
      && this.index() >= this.moveCount(),
  );

  readonly errorMessage = computed(() => {
    const error = this.store.watchError();

    if (error?.status === 404) {
      return 'Bulmaca çözümü bulunamadı.';
    }

    if (error) {
      return profileErrorMessage(error);
    }

    if (this.data() && !this.prepared()) {
      return 'Bulmaca hamleleri doğrulanamadı.';
    }

    return '';
  });

  readonly themes = computed(() =>
    getProfileThemes(this.data()?.themes ?? ''),
  );

  readonly difficulty = computed(() => {
    const rating = this.data()?.rating ?? 0;

    if (rating <= 1000) {
      return 'Kolay';
    }

    if (rating <= 2000) {
      return 'Orta';
    }

    return 'Zor';
  });

  readonly formatDate = (value: string) => formatProfileDate(value, this.language.locale());

  constructor() {
    effect(() => {
      const attemptId = this.attemptId();
      this.auth.generation();
      const authenticated = this.auth.isAuthenticated();

      untracked(() => {
        this.pause();
        this.index.set(0);
        this.flipped.set(false);
        this.store.clearWatch();

        if (authenticated) {
          void this.store.loadWatch(attemptId);
        }
      });
    });

    effect(() => {
      const prepared = this.prepared();

      untracked(() => {
        this.pause();
        this.index.set(0);

        if (prepared) {
          this.flipped.set(prepared.solverSide === 'b');
        }
      });
    });

    this.destroyRef.onDestroy(() => {
      this.pause();
      this.store.clearWatch();
    });
  }

  goTo(target: number): void {
    this.pause();
    this.setIndex(target);
  }

  first(): void {
    this.goTo(0);
  }

  previous(): void {
    this.goTo(this.index() - 1);
  }

  next(): void {
    this.goTo(this.index() + 1);
  }

  last(): void {
    this.goTo(this.moveCount());
  }

  seek(event: Event): void {
    const target = event.target as HTMLInputElement;

    this.goTo(Number(target.value));
  }

  flip(): void {
    this.flipped.update(value => !value);
  }

  togglePlayback(): void {
    if (this.playing()) {
      this.pause();
      return;
    }

    this.play();
  }

  setSpeed(speed: PlaybackSpeed): void {
    if (!this.speeds.includes(speed)) {
      return;
    }

    const wasPlaying = this.playing();

    this.pause();
    this.speed.set(speed);

    if (wasPlaying) {
      this.play();
    }
  }

  play(): void {
    if (!this.prepared() || !this.auth.isAuthenticated()) {
      return;
    }

    this.pause();

    if (this.finished()) {
      this.index.set(0);
    }

    this.playing.set(true);

    this.timer = setInterval(() => {
      if (!this.prepared() || !this.auth.isAuthenticated()) {
        this.pause();
        return;
      }

      this.setIndex(this.index() + 1);

      if (this.finished()) {
        this.pause();
      }
    }, 1000 / this.speed());
  }

  pause(): void {
    if (this.timer !== null) {
      clearInterval(this.timer);
      this.timer = null;
    }

    this.playing.set(false);
  }

  retry(): void {
    this.pause();
    this.index.set(0);

    void this.store.loadWatch(this.attemptId());
  }

  close(): void {
    this.pause();
    this.closed.emit();
  }

  onVisibilityChange(): void {
    if (document.hidden) {
      this.pause();
    }
  }

  private setIndex(target: number): void {
    if (!this.prepared() || !Number.isFinite(target)) {
      return;
    }

    this.index.set(
      Math.max(
        0,
        Math.min(Math.trunc(target), this.moveCount()),
      ),
    );
  }
}