import {
  Injectable,
  DestroyRef,
  computed,
  effect,
  inject,
  signal,
  untracked,
} from '@angular/core';

import {
  Subject,
  firstValueFrom,
  takeUntil,
} from 'rxjs';

import { ProfileApi } from './profile-api';
import { AuthSessionStore } from './auth-session-store';
import { ApiError } from '../models/api-error';

import {
  ProfileSummary,
  ProfileHistoryItem,
  ProfileWatchData,
} from '../models/profile-response';

import {
  PROFILE_DEFAULT_PAGE_SIZE,
  PROFILE_MAX_PAGE,
  isProfileAttemptId,
} from '../models/profile-request';

interface ProfileState {
  readonly summary: ProfileSummary | null;
  readonly summaryLoading: boolean;
  readonly summaryError: ApiError | null;

  readonly history: readonly ProfileHistoryItem[];
  readonly historyPage: number;
  readonly historyTotal: number;
  readonly historyLoaded: boolean;
  readonly historyLoading: boolean;
  readonly historyError: ApiError | null;

  readonly watch: ProfileWatchData | null;
  readonly watchLoading: boolean;
  readonly watchError: ApiError | null;
}

function initialState(): ProfileState {
  return {
    summary: null,
    summaryLoading: false,
    summaryError: null,

    history: [],
    historyPage: 0,
    historyTotal: 0,
    historyLoaded: false,
    historyLoading: false,
    historyError: null,

    watch: null,
    watchLoading: false,
    watchError: null,
  };
}

@Injectable()
export class ProfileStore {
  private readonly api = inject(ProfileApi);
  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private readonly internalState = signal(initialState());
  private readonly ownerGeneration = signal(
    this.auth.generation(),
  );

  private readonly cancelSummary$ = new Subject<void>();
  private readonly cancelHistory$ = new Subject<void>();
  private readonly cancelWatch$ = new Subject<void>();

  private summaryRequest = 0;
  private historyRequest = 0;
  private watchRequest = 0;

  private destroyed = false;

  readonly pageSize = PROFILE_DEFAULT_PAGE_SIZE;

  readonly state = computed(() =>
    this.auth.isAuthenticated()
      && this.ownerGeneration() === this.auth.generation()
      ? this.internalState()
      : initialState(),
  );

  readonly summary = computed(() => this.state().summary);
  readonly summaryLoading = computed(
    () => this.state().summaryLoading,
  );
  readonly summaryError = computed(
    () => this.state().summaryError,
  );

  readonly history = computed(() => this.state().history);
  readonly historyPage = computed(
    () => this.state().historyPage,
  );
  readonly historyTotal = computed(
    () => this.state().historyTotal,
  );
  readonly historyLoaded = computed(
    () => this.state().historyLoaded,
  );
  readonly historyLoading = computed(
    () => this.state().historyLoading,
  );
  readonly historyError = computed(
    () => this.state().historyError,
  );

  readonly watch = computed(() => this.state().watch);
  readonly watchLoading = computed(
    () => this.state().watchLoading,
  );
  readonly watchError = computed(
    () => this.state().watchError,
  );

  readonly achievements = computed(
    () => this.summary()?.achievements ?? [],
  );

  readonly unlockedAchievements = computed(
    () => this.achievements().filter(item => item.unlocked),
  );

  readonly lockedAchievements = computed(
    () => this.achievements().filter(item => !item.unlocked),
  );

  readonly unlockedAchievementCount = computed(
    () => this.unlockedAchievements().length,
  );

  readonly achievementProgress = computed(() => {
    const total = this.summary()?.achievementCount ?? 0;

    return total > 0
      ? this.unlockedAchievementCount() / total
      : 0;
  });

  readonly hasMoreHistory = computed(() =>
    this.historyLoaded()
      && this.historyPage() < PROFILE_MAX_PAGE
      && this.historyPage() * this.pageSize
        < this.historyTotal(),
  );

  constructor() {
    effect(() => {
      const generation = this.auth.generation();
      const authenticated = this.auth.isAuthenticated();

      untracked(() => {
        if (this.ownerGeneration() !== generation) {
          this.clear();
        }

        if (authenticated) {
          void this.loadSummary();
        }
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.clear();

      this.cancelSummary$.complete();
      this.cancelHistory$.complete();
      this.cancelWatch$.complete();
    });
  }

  async loadSummary(force = false): Promise<void> {
    if (!this.prepareSession()) {
      return;
    }

    if (this.summaryLoading()) {
      return;
    }

    if (!force && this.summary()) {
      return;
    }

    const generation = this.auth.generation();
    const request = ++this.summaryRequest;

    this.patch({
      summaryLoading: true,
      summaryError: null,
    });

    try {
      const summary = await firstValueFrom(
        this.api.getProfile().pipe(
          takeUntil(this.cancelSummary$),
        ),
      );

      if (!this.isCurrent(generation)
        || request !== this.summaryRequest) {
        return;
      }

      this.patch({
        summary,
        summaryLoading: false,
        summaryError: null,
      });
    } catch (error) {
      if (!this.isCurrent(generation)
        || request !== this.summaryRequest) {
        return;
      }

      this.patch({
        summaryLoading: false,
        summaryError: ApiError.fromUnknown(error),
      });
    }
  }

  refreshSummary(): Promise<void> {
    return this.loadSummary(true);
  }

  loadHistory(): Promise<void> {
    if (!this.prepareSession()
      || this.historyLoaded()
      || this.historyLoading()) {
      return Promise.resolve();
    }

    return this.requestHistory(1, false);
  }

  loadMoreHistory(): Promise<void> {
    if (!this.prepareSession()
      || this.historyLoading()
      || !this.hasMoreHistory()) {
      return Promise.resolve();
    }

    return this.requestHistory(
      this.historyPage() + 1,
      true,
    );
  }

  refreshHistory(): Promise<void> {
    if (!this.prepareSession()) {
      return Promise.resolve();
    }

    return this.requestHistory(1, false);
  }

  retryHistory(): Promise<void> {
    if (!this.prepareSession()
      || this.historyLoading()
      || !this.historyError()) {
      return Promise.resolve();
    }

    return this.requestHistory(
      this.failedHistoryPage,
      this.failedHistoryAppend,
    );
  }

  private failedHistoryPage = 1;
  private failedHistoryAppend = false;

  private async requestHistory(
    page: number,
    append: boolean,
  ): Promise<void> {
    if (!this.prepareSession()) {
      return;
    }

    const generation = this.auth.generation();
    const request = ++this.historyRequest;

    this.cancelHistory$.next();

    this.patch({
      historyLoading: true,
      historyError: null,
    });

    try {
      const response = await firstValueFrom(
        this.api.getHistory({
          page,
          pageSize: this.pageSize,
        }).pipe(
          takeUntil(this.cancelHistory$),
        ),
      );

      if (!this.isCurrent(generation)
        || request !== this.historyRequest) {
        return;
      }

      const items = append
        ? [...this.history(), ...response.items]
        : [...response.items];

      const unique = new Map(
        items.map(item => [item.id, item]),
      );

      this.patch({
        history: [...unique.values()],
        historyPage: response.page,
        historyTotal: response.total,
        historyLoaded: true,
        historyLoading: false,
        historyError: null,
      });
    } catch (error) {
      if (!this.isCurrent(generation)
        || request !== this.historyRequest) {
        return;
      }

      this.failedHistoryPage = page;
      this.failedHistoryAppend = append;

      this.patch({
        historyLoading: false,
        historyError: ApiError.fromUnknown(error),
      });
    }
  }

  async loadWatch(attemptId: number): Promise<void> {
    if (!this.prepareSession()) {
      return;
    }

    const generation = this.auth.generation();
    const request = ++this.watchRequest;

    this.cancelWatch$.next();

    this.patch({
      watch: null,
      watchLoading: false,
      watchError: null,
    });

    if (!isProfileAttemptId(attemptId)) {
      this.patch({
        watchError: new ApiError(
          'api',
          400,
          'INVALID_PROFILE_ATTEMPT_ID',
        ),
      });

      return;
    }

    this.patch({ watchLoading: true });

    try {
      const watch = await firstValueFrom(
        this.api.getWatchData(attemptId).pipe(
          takeUntil(this.cancelWatch$),
        ),
      );

      if (!this.isCurrent(generation)
        || request !== this.watchRequest) {
        return;
      }

      this.patch({
        watch,
        watchLoading: false,
        watchError: null,
      });
    } catch (error) {
      if (!this.isCurrent(generation)
        || request !== this.watchRequest) {
        return;
      }

      this.patch({
        watchLoading: false,
        watchError: ApiError.fromUnknown(error),
      });
    }
  }

  clearWatch(): void {
    ++this.watchRequest;
    this.cancelWatch$.next();

    this.patch({
      watch: null,
      watchLoading: false,
      watchError: null,
    });
  }

  clear(): void {
    ++this.summaryRequest;
    ++this.historyRequest;
    ++this.watchRequest;

    this.cancelSummary$.next();
    this.cancelHistory$.next();
    this.cancelWatch$.next();

    this.failedHistoryPage = 1;
    this.failedHistoryAppend = false;

    this.internalState.set(initialState());
    this.ownerGeneration.set(this.auth.generation());
  }

  private prepareSession(): boolean {
    if (this.destroyed) {
      return false;
    }

    if (this.ownerGeneration() !== this.auth.generation()) {
      this.clear();
    }

    return this.auth.isAuthenticated();
  }

  private isCurrent(generation: number): boolean {
    return !this.destroyed
      && this.auth.isAuthenticated()
      && this.auth.generation() === generation
      && this.ownerGeneration() === generation;
  }

  private patch(changes: Partial<ProfileState>): void {
    this.internalState.update(state => ({
      ...state,
      ...changes,
    }));
  }
}