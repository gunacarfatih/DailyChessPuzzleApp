import {
  computed,
  DestroyRef,
  inject,
  Injectable,
  signal,
} from '@angular/core';

import { firstValueFrom } from 'rxjs';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { BonusApi } from './bonus-api';
import { AuthSessionStore } from './auth-session-store';
import { BonusPuzzleResponse } from '../models/bonus-response';

export type BonusAvailabilityStatus =
  | 'idle'
  | 'guest'
  | 'loading'
  | 'locked'
  | 'available'
  | 'active'
  | 'completed'
  | 'expired'
  | 'depleted'
  | 'error';

interface AvailabilityState {
  readonly status: BonusAvailabilityStatus;
  readonly puzzle: BonusPuzzleResponse | null;
}

@Injectable()
export class BonusAvailability {
  private readonly api = inject(BonusApi);
  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private readonly owner = signal(this.auth.generation());

  private readonly internalState = signal<AvailabilityState>({
    status: 'idle',
    puzzle: null,
  });

  private requestGeneration = 0;
  private destroyed = false;

  readonly state = computed<AvailabilityState>(() =>
    this.owner() === this.auth.generation()
      ? this.internalState()
      : {
          status: 'idle',
          puzzle: null,
        },
  );

  readonly status = computed(() => this.state().status);

  readonly puzzle = computed(() => this.state().puzzle);

  readonly canPlay = computed(() =>
    this.status() === 'available' ||
    this.status() === 'active',
  );

  readonly isFinished = computed(() =>
    ['completed', 'expired', 'depleted'].includes(
      this.status(),
    ),
  );

  readonly title = computed(() => {
    switch (this.status()) {
      case 'guest':
        return 'Giriş gerekli';

      case 'locked':
        return 'Bonus kilitli';

      case 'available':
        return 'Bonus hazır!';

      case 'active':
        return 'Bonus devam ediyor';

      case 'completed':
        return 'Bonus tamamlandı';

      case 'expired':
        return 'Bonus süresi doldu';

      case 'depleted':
        return 'Bonus puanı tükendi';

      case 'error':
        return 'Durum alınamadı';

      default:
        return 'Bonus kontrol ediliyor';
    }
  });

  readonly description = computed(() => {
    switch (this.status()) {
      case 'guest':
        return 'Bonus bulmacaya erişmek için giriş yap.';

      case 'locked':
        return 'Günlük bulmacayı hatasız ve ipucusuz tamamla.';

      case 'available':
        return 'Beş dakikalık bonus mücadelesine başlayabilirsin.';

      case 'active':
        return 'Başlattığın bonus bulmacaya devam edebilirsin.';

      case 'completed':
        return 'Bugünkü bonus bulmacayı tamamladın.';

      case 'expired':
        return 'Bugünkü bonus süren sona erdi.';

      case 'depleted':
        return 'Bugünkü bonus oturumun sona erdi.';

      case 'error':
        return 'Bonus durumu şu anda kontrol edilemiyor.';

      default:
        return 'Lütfen bekle.';
    }
  });

  readonly buttonText = computed(() => {
    switch (this.status()) {
      case 'guest':
        return 'Giriş Yap';

      case 'locked':
        return 'Günlük Bulmacayı Çöz';

      case 'available':
        return 'Bonus Bulmacaya Git';

      case 'active':
        return 'Bonus Bulmacaya Devam Et';

      case 'completed':
      case 'expired':
      case 'depleted':
        return 'Sonucu Gör';

      default:
        return 'Bonus Bulmaca';
    }
  });

  readonly targetRoute = computed(() => {
    switch (this.status()) {
      case 'guest':
        return '/login';

      case 'locked':
        return '/puzzle/daily';

      default:
        return '/puzzle/bonus';
    }
  });

  constructor() {
    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.requestGeneration++;
    });
  }

  async refresh(): Promise<void> {
    if (this.destroyed) {
      return;
    }

    const owner = this.auth.generation();

    if (
      this.owner() === owner &&
      this.status() === 'loading'
    ) {
      return;
    }

    this.owner.set(owner);

    const request = ++this.requestGeneration;

    if (!this.auth.isAuthenticated()) {
      this.internalState.set({
        status: 'guest',
        puzzle: null,
      });

      return;
    }

    this.internalState.set({
      status: 'loading',
      puzzle: null,
    });

    try {
      const puzzle = await firstValueFrom(
        this.api.getStatus().pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.isCurrent(request, owner)) {
        return;
      }

      this.internalState.set({
        status: this.resolveStatus(puzzle),
        puzzle,
      });
    } catch {
      if (!this.isCurrent(request, owner)) {
        return;
      }

      this.internalState.set({
        status: 'error',
        puzzle: null,
      });
    }
  }

  clear(): void {
    this.requestGeneration++;
    this.owner.set(this.auth.generation());

    this.internalState.set({
      status: 'idle',
      puzzle: null,
    });
  }

  private resolveStatus(
    puzzle: BonusPuzzleResponse,
  ): BonusAvailabilityStatus {
    if (!puzzle.isEligible) {
      return 'locked';
    }

    if (puzzle.isScoreDepleted) {
      return 'depleted';
    }

    if (puzzle.isExpired) {
      return 'expired';
    }

    if (puzzle.isCompleted) {
      return 'completed';
    }

    if (puzzle.startedAtUtc !== null) {
      return 'active';
    }

    return 'available';
  }

  private isCurrent(
    request: number,
    owner: number,
  ): boolean {
    return (
      !this.destroyed &&
      request === this.requestGeneration &&
      owner === this.auth.generation()
    );
  }
}