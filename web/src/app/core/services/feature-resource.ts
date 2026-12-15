import {
  computed,
  DestroyRef,
  effect,
  inject,
  signal,
  untracked,
} from '@angular/core';

import {
  firstValueFrom,
  Observable,
} from 'rxjs';

import {
  takeUntilDestroyed,
} from '@angular/core/rxjs-interop';

import { ApiError } from '../models/api-error';

import {
  createFeatureResourceState,
  FeatureResourceState,
} from '../models/feature-state';

import { FeatureStoreScope } from './feature-store-scope';

export class FeatureResource<T> {
  private readonly destroyRef = inject(DestroyRef);

  private readonly internalState =
    signal<FeatureResourceState<T>>(
      createFeatureResourceState<T>(),
    );

  private readonly ownerGeneration: ReturnType<typeof signal<number>>;
  private readonly ownerRevision: ReturnType<typeof signal<number>>;

  readonly state = computed(() =>
    this.isCurrentOwner()
      ? this.internalState()
      : createFeatureResourceState<T>(),
  );

  readonly data = computed(() => this.state().data);

  readonly loading = computed(() =>
    this.state().phase === 'loading',
  );

  readonly error = computed(() => this.state().error);

  readonly ready = computed(() =>
    this.state().phase === 'ready',
  );

  constructor(
    private readonly scope: FeatureStoreScope,
    private readonly key: string,
  ) {
    this.ownerGeneration = signal(scope.generation());
    this.ownerRevision = signal(scope.revision());

    effect(() => {
      const generation = this.scope.generation();
      const revision = this.scope.revision();

      untracked(() => {
        if (
          this.ownerGeneration() !== generation
          || this.ownerRevision() !== revision
        ) {
          this.internalState.set(
            createFeatureResourceState<T>(),
          );

          this.ownerGeneration.set(generation);
          this.ownerRevision.set(revision);
        }
      });
    });
  }

  async load(
    request: () => Observable<T>,
    options: {
      readonly exclusive?: boolean;
      readonly preserveData?: boolean;
    } = {},
  ): Promise<T | null> {
    this.scope.synchronize();
    this.synchronizeOwner();

    const token = options.exclusive
      ? this.scope.tryBeginExclusive(this.key)
      : this.scope.begin(this.key);

    if (!token) {
      return null;
    }

    this.internalState.set({
      data: options.preserveData
        ? this.internalState().data
        : null,
      phase: 'loading',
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

      this.internalState.set({
        data: result,
        phase: 'ready',
        error: null,
      });

      return result;
    } catch (error: unknown) {
      if (this.scope.isCurrent(token)) {
        this.internalState.update(state => ({
          ...state,
          phase: 'error',
          error: ApiError.fromUnknown(error),
        }));
      }

      return null;
    } finally {
      this.scope.finish(token);
    }
  }

  reset(): void {
    this.scope.invalidate(this.key);
    this.synchronizeOwner();

    this.internalState.set(
      createFeatureResourceState<T>(),
    );
  }

  private isCurrentOwner(): boolean {
    return this.scope.isCurrentOwner()
      && this.ownerGeneration() === this.scope.generation()
      && this.ownerRevision() === this.scope.revision();
  }

  private synchronizeOwner(): void {
    if (!this.isCurrentOwner()) {
      this.internalState.set(
        createFeatureResourceState<T>(),
      );

      this.ownerGeneration.set(this.scope.generation());
      this.ownerRevision.set(this.scope.revision());
    }
  }
}
