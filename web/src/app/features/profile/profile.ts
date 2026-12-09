import { ChessContent } from '../../core/i18n/chess-content';
import { Language } from '../../core/i18n/language';
import { LocalizedText } from '../../core/i18n/localized-text';
import { TranslocoPipe } from '@jsverse/transloco';
import {
  Component,
  computed,
  effect,
  inject,
  signal,
} from '@angular/core';

import { RouterLink } from '@angular/router';
import { ProfileWatch } from './watch/profile-watch';

import {
  AuthSessionStore,
} from '../../core/services/auth-session-store';

import {
  ProfileStore,
} from '../../core/services/profile-store';

import {
  rankLabel,
  rankClass,
  formatNumber,
  formatDuration,
  formatProfileDate,
  profileErrorMessage,
} from './profile-display';

type ProfileSection =
  | 'statistics'
  | 'achievements'
  | 'history';

type AchievementFilter =
  | 'all'
  | 'unlocked'
  | 'locked';

@Component({
  selector: 'app-profile',
  imports: [ChessContent, LocalizedText, TranslocoPipe, RouterLink, ProfileWatch],
  providers: [ProfileStore],
  templateUrl: './profile.html',
  styleUrl: './profile.scss',
})
export class Profile {
  readonly language = inject(Language);
  readonly auth = inject(AuthSessionStore);
  readonly store = inject(ProfileStore);
  readonly selectedAttempt = signal<number | null>(null);

  readonly rankLabel = rankLabel;
  readonly rankClass = rankClass;
  readonly formatNumber = (value: number) => formatNumber(value, this.language.locale());
  readonly formatDuration = (value: number) => formatDuration(value, this.language.locale());
  readonly formatDate = (value: string) => formatProfileDate(value, this.language.locale());

  readonly sections = signal<
    Record<ProfileSection, boolean>
  >({
    statistics: false,
    achievements: false,
    history: false,
  });

  readonly achievementFilter =
    signal<AchievementFilter>('all');

  readonly filters: readonly {
    value: AchievementFilter;
    label: string;
  }[] = [
    { value: 'all', label: 'Tümü' },
    { value: 'unlocked', label: 'Kazanılanlar' },
    { value: 'locked', label: 'Kilitli' },
  ];

  readonly displayName = computed(() => {
    const username = this.auth.username()?.trim();

    if (username) {
      return username;
    }

    const fullName = [
      this.auth.firstName(),
      this.auth.lastName(),
    ].filter(Boolean).join(' ').trim();

    return fullName || 'Oyuncu';
  });

  readonly initials = computed(() =>
    Array.from(this.displayName())
      .slice(0, 2)
      .join('')
      .toLocaleUpperCase(this.language.locale()),
  );

  readonly summaryError = computed(() =>
    profileErrorMessage(this.store.summaryError()),
  );

  readonly historyError = computed(() =>
    profileErrorMessage(this.store.historyError()),
  );

  readonly visibleAchievements = computed(() => {
    switch (this.achievementFilter()) {
      case 'unlocked':
        return this.store.unlockedAchievements();
      case 'locked':
        return this.store.lockedAchievements();
      default:
        return this.store.achievements();
    }
  });

  readonly statistics = computed(() => {
    const profile = this.store.summary();

    if (!profile) {
      return [];
    }

    return [
      {
        label: 'Toplam çözüm',
        value: this.formatNumber(profile.solved),
      },
      {
        label: 'Günlük bulmaca',
        value: this.formatNumber(profile.dailySolved),
      },
      {
        label: 'Bonus bulmaca',
        value: this.formatNumber(profile.bonusSolved),
      },
      {
        label: 'Kusursuz çözüm',
        value: this.formatNumber(profile.perfect),
      },
      {
        label: 'İpucusuz çözüm',
        value: this.formatNumber(profile.noHint),
      },
      {
        label: 'Hatasız çözüm',
        value: this.formatNumber(profile.noWrong),
      },
      {
        label: 'Zor bulmaca',
        value: this.formatNumber(profile.hardSolved),
      },
      {
        label: 'Ortalama süre',
        value: this.formatDuration(profile.averageSeconds),
      },
      {
        label: 'Ortalama hata',
        value: this.formatNumber(profile.averageWrongMoves),
      },
    ];
  });

  constructor() {
    effect(() => {
      this.auth.generation();

      this.sections.set({
        statistics: false,
        achievements: false,
        history: false,
      });

      this.achievementFilter.set('all');
      this.selectedAttempt.set(null);
    });
  }

  toggleSection(section: ProfileSection): void {
    const opened = !this.sections()[section];

    this.sections.update(current => ({
      ...current,
      [section]: opened,
    }));

    if (section === 'history' && opened) {
      void this.store.loadHistory();
    }
  }

  selectAchievementFilter(
    filter: AchievementFilter,
  ): void {
    this.achievementFilter.set(filter);
  }

  refresh(): void {
    void this.store.refreshSummary();

    if (this.sections().history) {
      void this.store.refreshHistory();
    }
  }

  retrySummary(): void {
    void this.store.refreshSummary();
  }

  retryHistory(): void {
    void this.store.retryHistory();
  }

  openWatch(attemptId: number): void {
    if (!this.auth.isAuthenticated()) {
      return;
    }

    if (!this.store.history().some(item => item.id === attemptId)) {
      return;
    }

    this.selectedAttempt.set(attemptId);
  }

  closeWatch(): void {
    this.selectedAttempt.set(null);
  }

  loadMore(): void {
    void this.store.loadMoreHistory();
  }
}