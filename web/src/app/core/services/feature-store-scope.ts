import {
  computed,
  DestroyRef,
  inject,
  signal,
} from '@angular/core';

import { AuthSessionStore } from './auth-session-store';

import type {
  FeatureRequestToken,
} from '../models/feature-state';

export class FeatureStoreScope {
  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private readonly owner = signal(this.auth.generation());
  private readonly epoch = signal(0);

  private readonly requests = new Map<string, number>();
  private readonly locks = new Map<string, FeatureRequestToken>();

  private sequence = 0;
  private destroyed = false;

  readonly generation = computed(() => this.auth.generation());

  readonly authenticated = computed(() =>
    this.auth.isAuthenticated(),
  );

  readonly isCurrentOwner = computed(() =>
    this.owner() === this.auth.generation(),
  );

  readonly revision = this.epoch.asReadonly();

  constructor() {
    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.requests.clear();
      this.locks.clear();
    });
  }

  synchronize(): void {
    if (!this.isCurrentOwner()) {
      this.reset();
    }
  }

  reset(): void {
    this.requests.clear();
    this.locks.clear();

    this.epoch.update(value => value + 1);
    this.owner.set(this.auth.generation());
  }

  begin(key: string): FeatureRequestToken {
    this.synchronize();

    const sequence = ++this.sequence;

    this.requests.set(key, sequence);

    return {
      generation: this.auth.generation(),
      epoch: this.epoch(),
      sequence,
      key,
    };
  }

  tryBeginExclusive(key: string): FeatureRequestToken | null {
    this.synchronize();

    if (this.destroyed || this.locks.has(key)) {
      return null;
    }

    const token = this.begin(key);

    this.locks.set(key, token);

    return token;
  }

  isCurrent(token: FeatureRequestToken): boolean {
    return !this.destroyed
      && this.isCurrentOwner()
      && token.generation === this.auth.generation()
      && token.epoch === this.epoch()
      && this.requests.get(token.key) === token.sequence;
  }

  finish(token: FeatureRequestToken): void {
    if (this.locks.get(token.key) === token) {
      this.locks.delete(token.key);
    }

    if (this.isCurrent(token)) {
      this.requests.delete(token.key);
    }
  }

  invalidate(key: string): void {
    this.requests.delete(key);
    this.locks.delete(key);
  }

  captureContext() {
    return {
      generation: this.generation(),
      revision: this.revision(),
    };
  }

  isContextCurrent(
    context: {
      generation: number;
      revision: number;
    },
  ): boolean {
    return !this.destroyed
      && this.isCurrentOwner()
      && context.generation === this.generation()
      && context.revision === this.revision();
  }
}
