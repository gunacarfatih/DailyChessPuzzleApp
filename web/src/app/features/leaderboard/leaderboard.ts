import { Language } from '../../core/i18n/language';
import { LocalizedText } from '../../core/i18n/localized-text';
import { TranslocoPipe } from '@jsverse/transloco';
import { getCountryOptions } from '../../core/constants/country-catalog';
import {
  Component,
  computed,
  DestroyRef,
  effect,
  untracked,
  inject,
} from '@angular/core';

import { RouterLink } from '@angular/router';

import {
  takeUntilDestroyed,
} from '@angular/core/rxjs-interop';

import {
  LeaderboardPeriod,
  LeaderboardEntry,
} from '../../core/models/leaderboard-response';

import {
  LeaderboardStore,
} from '../../core/services/leaderboard-store';

import {
  LeaderboardSignalr,
} from '../../core/services/leaderboard-signalr';

import {
  AuthSessionStore,
} from '../../core/services/auth-session-store';

@Component({
  selector: 'app-leaderboard',
  imports: [LocalizedText, TranslocoPipe, RouterLink],
  providers: [
    LeaderboardStore,
  ],
  templateUrl: './leaderboard.html',
  styleUrl: './leaderboard.scss',
})
export class Leaderboard {
  readonly language = inject(Language);

  readonly formatNumber = (value: number) =>
    new Intl.NumberFormat(this.language.locale(), {
      maximumFractionDigits: 0,
    }).format(value);
  readonly store = inject(LeaderboardStore);
  readonly live = inject(LeaderboardSignalr);
  readonly auth = inject(AuthSessionStore);

  private readonly destroyRef = inject(DestroyRef);

  readonly countries = computed(() => getCountryOptions(this.language.locale()));

  readonly podium = computed(() => {
    const entries = this.store.rankings();

    return [1, 2, 3]
      .map(rank => entries.find(entry => entry.rank === rank))
      .filter((entry): entry is LeaderboardEntry => entry !== undefined);
  });

  readonly remainingRankings = computed(() => {
    const podiumIds = new Set(
      this.podium().map(entry => entry.publicId),
    );

    return this.store.rankings().filter(
      entry => !podiumIds.has(entry.publicId),
    );
  });

  readonly periods: readonly {
    value: LeaderboardPeriod;
    label: string;
  }[] = [
    { value: 'daily', label: 'Günlük' },
    { value: 'weekly', label: 'Haftalık' },
    { value: 'monthly', label: 'Aylık' },
    { value: 'alltime', label: 'Tüm Zamanlar' },
  ];

  readonly connectionText = computed(() => {
    switch (this.live.status()) {
      case 'connected':
        return 'Canlı';

      case 'connecting':
        return 'Bağlanıyor';

      case 'reconnecting':
        return 'Yeniden bağlanıyor';

      case 'error':
        return 'Canlı bağlantı kullanılamıyor';

      default:
        return 'Çevrimdışı';
    }
  });

  readonly dateRange = computed(() => {
    const period = this.store.activePeriod();

    if (!period) {
      return '';
    }

    if (!period.startDate && !period.endDate) {
      return 'Tüm zamanların sıralaması';
    }

    const start = this.formatDate(period.startDate);
    const end = this.formatDate(period.endDate);

    if (start === end) {
      return start;
    }

    return [start, end].filter(Boolean).join(' – ');
  });

  readonly lastUpdated = computed(() => {
    const timestamp = this.store.updatedAt();

    if (timestamp === null) {
      return '';
    }

    return new Intl.DateTimeFormat(this.language.locale(), {
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
    }).format(timestamp);
  });

  constructor() {
    const releaseLive = this.live.acquireDaily();

    this.destroyRef.onDestroy(releaseLive);

    this.live.updates$
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe(() => {
        this.store.scheduleRefresh();
      });

    this.live.reconnected$
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe(() => {
        this.store.scheduleRefresh();
      });

    effect(() => {
      const country = this.store.country();

      untracked(() => {
        void this.live.setCountry(country);
      });
    });

    void this.live.setCountry(this.store.country());
    void this.live.connect();
  }

  selectPeriod(period: LeaderboardPeriod): void {
    this.store.setPeriod(period);
  }

  selectCountry(event: Event): void {
    const target = event.target as HTMLSelectElement;

    this.store.setCountry(target.value || null);
  }

  refresh(): void {
    void this.store.refresh();
  }

  reconnect(): void {
    void this.live.connect();
  }

  isCurrentUser(entry: LeaderboardEntry): boolean {
    return this.store.currentUser()?.publicId ===
      entry.publicId;
  }

  initials(username: string): string {
    return Array.from(username.trim())
      .slice(0, 2)
      .join('')
      .toLocaleUpperCase(this.language.locale()) || '?';
  }

  private formatDate(value: string | null): string {
    if (!value) {
      return '';
    }

    return new Intl.DateTimeFormat(this.language.locale(), {
      day: 'numeric',
      month: 'long',
      year: 'numeric',
      timeZone: 'UTC',
    }).format(new Date(`${value}T00:00:00Z`));
  }
}
