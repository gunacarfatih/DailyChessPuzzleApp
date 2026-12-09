import { LeaderboardPreferences } from './leaderboard-preferences';
import {
  computed,
  DestroyRef,
  effect,
  inject,
  Injectable,
  signal,
  untracked,
} from '@angular/core';

import { firstValueFrom, Subject, takeUntil } from 'rxjs';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { LeaderboardApi } from './leaderboard-api';
import { AuthSessionStore } from './auth-session-store';

import { ApiError } from '../models/api-error';

import {
  LeaderboardPeriod,
  LeaderboardResponse,
  selectLeaderboardPeriod,
  isLeaderboardPeriod,
} from '../models/leaderboard-response';

import {
  normalizeLeaderboardCountry,
} from '../models/leaderboard-request';

interface LeaderboardState {
  readonly response: LeaderboardResponse | null;
  readonly loading: boolean;
  readonly error: ApiError | null;
  readonly updatedAt: number | null;
}

function initialState(): LeaderboardState {
  return {
    response: null,
    loading: false,
    error: null,
    updatedAt: null,
  };
}

@Injectable()
export class LeaderboardStore {
  private readonly api = inject(LeaderboardApi);
  private readonly preferences = inject(LeaderboardPreferences);
  private readonly initialPreference = this.preferences.load();
  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private readonly internalState = signal(initialState());

  private readonly selectedPeriod =
    signal<LeaderboardPeriod>(this.initialPreference.period);

  private readonly selectedCountry =
    signal<string | null>(this.initialPreference.country);

  private readonly ownerGeneration =
    signal(this.auth.generation());

  private requestGeneration = 0;

  private readonly cancelRequest$ = new Subject<void>();

  private readonly refreshIntervalMs = 2000;
  private readonly rateLimitDelayMs = 15000;

  private lastRequestAt = 0;
  private retryNotBefore = 0;
  private destroyed = false;
  private pendingRefresh = false;

  private refreshTimer:
    ReturnType<typeof setTimeout> | null = null;

  readonly period = this.selectedPeriod.asReadonly();
  readonly country = this.selectedCountry.asReadonly();

  readonly state = computed(() =>
    this.ownerGeneration() === this.auth.generation()
      ? this.internalState()
      : initialState(),
  );

  readonly response = computed(
    () => this.state().response,
  );

  readonly loading = computed(
    () => this.state().loading,
  );

  readonly error = computed(
    () => this.state().error,
  );

  readonly updatedAt = computed(
    () => this.state().updatedAt,
  );

  readonly activePeriod = computed(() => {
    const response = this.response();

    return response
      ? selectLeaderboardPeriod(response, this.period())
      : null;
  });

  readonly rankings = computed(
    () => this.activePeriod()?.rankings ?? [],
  );

  readonly currentUser = computed(
    () => this.activePeriod()?.currentUser ?? null,
  );

  readonly currentUserOutsideRankings = computed(() => {
    const user = this.currentUser();

    return user !== null &&
      !this.rankings().some(
        entry => entry.publicId === user.publicId,
      );
  });

  readonly errorMessage = computed(() => {
    const error = this.error();

    if (!error) {
      return null;
    }

    if (error.status === 429) {
      return 'Çok fazla istek gönderildi. Biraz sonra tekrar deneyin.';
    }

    if (error.kind === 'connection') {
      return 'Sunucuya bağlanılamadı.';
    }

    if (error.kind === 'timeout') {
      return 'İstek zaman aşımına uğradı.';
    }

    if (error.kind === 'invalidResponse') {
      return 'Sunucudan geçersiz sıralama verisi alındı.';
    }

    return 'Liderlik tablosu yüklenemedi.';
  });

  constructor() {
    effect(() => {
      const generation = this.auth.generation();

      untracked(() => {
        if (this.ownerGeneration() !== generation) {
          this.clear();
        }

        if (Date.now() < this.retryNotBefore) {
          this.scheduleRefresh();
          return;
        }

        void this.load();
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.cancelRequest$.next();
      this.cancelRequest$.complete();
      this.requestGeneration++;
      this.cancelRefreshTimer();
    });
  }

  setPeriod(period: LeaderboardPeriod): void {
    if (
      !isLeaderboardPeriod(period) ||
      period === this.period()
    ) {
      return;
    }

    this.selectedPeriod.set(period);
    this.savePreferences();
  }

  setCountry(country: string | null): void {
    const normalized = normalizeLeaderboardCountry(country);

    if (normalized === this.country()) {
      return;
    }

    this.selectedCountry.set(normalized);
    this.savePreferences();
    this.clear();

    void this.load();
  }

  async load(force = false): Promise<void> {
    if (this.destroyed) {
      return;
    }

    if (this.loading()) {
      if (force) {
        this.pendingRefresh = true;
      }

      return;
    }

    if (!force && this.response()) {
      return;
    }

    const owner = this.auth.generation();
    const request = ++this.requestGeneration;

    this.cancelRequest$.next();
    this.lastRequestAt = Date.now();
    const country = this.country();

    this.ownerGeneration.set(owner);

    this.internalState.update(state => ({
      ...state,
      loading: true,
      error: null,
    }));

    try {
      const response = await firstValueFrom(
        this.api.getLeaderboard({
          country,
        }).pipe(
          takeUntil(this.cancelRequest$),
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.isCurrent(request, owner, country)) {
        return;
      }

      this.internalState.set({
        response,
        loading: false,
        error: null,
        updatedAt: Date.now(),
      });
    } catch (error: unknown) {
      if (!this.isCurrent(request, owner, country)) {
        return;
      }

      const apiError = ApiError.fromUnknown(error);

      if (apiError.status === 429) {
        this.retryNotBefore =
          Date.now() + this.rateLimitDelayMs;
      }

      this.internalState.update(state => ({
        ...state,
        loading: false,
        error: apiError,
      }));
    } finally {
      if (
        this.isCurrent(request, owner, country) &&
        this.pendingRefresh
      ) {
        this.pendingRefresh = false;
        this.scheduleRefresh();
      }
    }
  }

  refresh(): Promise<void> {
    this.cancelRefreshTimer();

    return this.load(true);
  }

  scheduleRefresh(): void {
    if (this.destroyed || this.refreshTimer !== null) {
      return;
    }

    const delay = Math.max(
      300,
      this.lastRequestAt + this.refreshIntervalMs - Date.now(),
      this.retryNotBefore - Date.now(),
    );

    this.refreshTimer = setTimeout(() => {
      this.refreshTimer = null;

      void this.load(true);
    }, delay);
  }

  clear(): void {
    this.cancelRequest$.next();
    this.requestGeneration++;
    this.pendingRefresh = false;

    this.cancelRefreshTimer();

    this.ownerGeneration.set(this.auth.generation());
    this.internalState.set(initialState());
  }

  private savePreferences(): void {
    this.preferences.save({
      period: this.period(),
      country: this.country(),
    });
  }

  private cancelRefreshTimer(): void {
    if (this.refreshTimer !== null) {
      clearTimeout(this.refreshTimer);
      this.refreshTimer = null;
    }
  }

  private isCurrent(
    request: number,
    owner: number,
    country: string | null,
  ): boolean {
    return !this.destroyed &&
      request === this.requestGeneration &&
      owner === this.auth.generation() &&
      country === this.country();
  }
}