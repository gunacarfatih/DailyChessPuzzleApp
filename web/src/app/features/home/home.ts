import { TranslocoPipe } from '@jsverse/transloco';
import {
  Component,
  computed,
  signal,
  DestroyRef,
  effect,
  inject,
  untracked,
} from '@angular/core';

import { firstValueFrom } from 'rxjs';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { LeaderboardApi } from '../../core/services/leaderboard-api';

import { RouterLink } from '@angular/router';
import { ProfileStore } from '../../core/services/profile-store';
import { Language } from '../../core/i18n/language';

import { Chessboard } from '../../shared/components/chessboard/chessboard';

import { BonusAvailability } from '../../core/services/bonus-availability';
import { AuthSessionStore } from '../../core/services/auth-session-store';

@Component({
  selector: 'app-home',
  imports: [TranslocoPipe, RouterLink, Chessboard],
  providers: [BonusAvailability, ProfileStore],
  templateUrl: './home.html',
  styleUrl: './home.scss',
})
export class Home {
  readonly additionalGameModes = [
    {
      title: 'Puzzle Rush',
      description: 'Süreye karşı mümkün olduğunca çok bulmaca çöz.',
      icon: '⚡',
      route: '/rush',
      requiresAuth: false,
    },
    {
      title: 'Puzzle Practice',
      description: 'Kendi hızında, farklı temalarda pratik yap.',
      icon: '♞',
      route: '/practice',
      requiresAuth: false,
    },
    {
      title: 'Puzzle Battle',
      description: 'Rakiplerinle gerçek zamanlı mücadele et.',
      icon: '⚔',
      route: '/battle',
      requiresAuth: true,
    },
  ] as const;

  readonly bonus = inject(BonusAvailability);
  readonly auth = inject(AuthSessionStore);

  readonly profile = inject(ProfileStore);
  private readonly language = inject(Language);

  private readonly leaderboardApi = inject(LeaderboardApi);
  private readonly destroyRef = inject(DestroyRef);

  private readonly scoreState = signal<{
    generation: number;
    value: number | undefined;
  }>({
    generation: -1,
    value: undefined,
  });

  readonly scoreLoading = signal(false);
  readonly scoreError = signal(false);

  private scoreRequest = 0;

  private readonly totalScore = computed(() => {
    const state = this.scoreState();

    return this.auth.isAuthenticated() &&
      state.generation === this.auth.generation()
      ? state.value
      : undefined;
  });

  async refreshTotalScore(): Promise<void> {
    const generation = this.auth.generation();
    const request = ++this.scoreRequest;

    this.scoreLoading.set(false);
    this.scoreError.set(false);

    if (!this.auth.isAuthenticated()) {
      this.scoreState.set({
        generation,
        value: undefined,
      });
      return;
    }

    this.scoreLoading.set(true);

    try {
      const response = await firstValueFrom(
        this.leaderboardApi.getLeaderboard({
          period: 'alltime',
        }).pipe(takeUntilDestroyed(this.destroyRef)),
      );

      if (
        request !== this.scoreRequest ||
        generation !== this.auth.generation() ||
        !this.auth.isAuthenticated()
      ) {
        return;
      }

      this.scoreState.set({
        generation,
        value: response.allTime.currentUser?.totalScore ?? 0,
      });
    } catch {
      if (
        request === this.scoreRequest &&
        generation === this.auth.generation()
      ) {
        this.scoreError.set(true);
      }
    } finally {
      if (
        request === this.scoreRequest &&
        generation === this.auth.generation()
      ) {
        this.scoreLoading.set(false);
      }
    }
  }

  protected readonly statistics = computed(() => {
    const summary = this.profile.summary();

    const format = (value: number | undefined): string =>
      value === undefined
        ? '—'
        : new Intl.NumberFormat(this.language.locale(), {
            maximumFractionDigits: 0,
          }).format(value);

    return [
      {
        label: 'totalScore',
        value: format(this.totalScore()),
        icon: '☆',
      },
      {
        label: 'solvedPuzzles',
        value: format(summary?.solved),
        icon: '♞',
      },
      {
        label: 'currentStreak',
        value: format(summary?.currentStreak),
        icon: '♜',
      },
    ];
  });

  refreshStatistics(): void {
    void this.profile.refreshSummary();
    void this.refreshTotalScore();
  }

  constructor() {
    effect(() => {
      this.auth.generation();
      this.auth.isAuthenticated();

      untracked(() => {
        void this.bonus.refresh();
        void this.refreshTotalScore();
      });
    });
  }

  refreshBonus(): void {
    void this.bonus.refresh();
  }
}
