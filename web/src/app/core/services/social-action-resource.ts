import {
  computed,
  DestroyRef,
  inject,
  signal,
} from '@angular/core';

import {
  firstValueFrom,
  Observable,
} from 'rxjs';

import {
  takeUntilDestroyed,
} from '@angular/core/rxjs-interop';

import { ApiError } from '../models/api-error';
import { FeatureStoreScope } from './feature-store-scope';

interface SocialActionState {
  readonly generation: number;
  readonly revision: number;
  readonly busy: boolean;
  readonly error: ApiError | null;
}

export class SocialActionResource {
  private readonly destroyRef = inject(DestroyRef);

  private readonly internalState = signal<SocialActionState>({
    generation: -1,
    revision: -1,
    busy: false,
    error: null,
  });

  readonly busy = computed(() =>
    this.isCurrentOwner()
      && this.internalState().busy,
  );

  readonly error = computed(() =>
    this.isCurrentOwner()
      ? this.internalState().error
      : null,
  );

  constructor(
    private readonly scope: FeatureStoreScope,
    private readonly key: string,
  ) {}

  async execute<T>(
    request: () => Observable<T>,
    onSuccess?: (result: T) => void,
  ): Promise<T | null> {
    this.scope.synchronize();

    if (!this.scope.authenticated()) {
      return null;
    }

    const token = this.scope.tryBeginExclusive(this.key);

    if (!token) {
      return null;
    }

    this.internalState.set({
      generation: token.generation,
      revision: token.epoch,
      busy: true,
      error: null,
    });

    try {
      const result = await firstValueFrom(
        request().pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.scope.isCurrent(token)) {
        return null;
      }

      onSuccess?.(result);

      return result;
    } catch (error: unknown) {
      if (this.scope.isCurrent(token)) {
        this.internalState.update(state => ({
          ...state,
          error: ApiError.fromUnknown(error),
        }));
      }

      return null;
    } finally {
      if (this.scope.isCurrent(token)) {
        this.internalState.update(state => ({
          ...state,
          busy: false,
        }));
      }

      this.scope.finish(token);
    }
  }

  private isCurrentOwner(): boolean {
    const state = this.internalState();

    return this.scope.isCurrentOwner()
      && state.generation === this.scope.generation()
      && state.revision === this.scope.revision();
  }
}
