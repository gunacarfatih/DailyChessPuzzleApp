import {
  Injectable,
  inject,
  signal,
  effect,
} from '@angular/core';

import { firstValueFrom } from 'rxjs';

import { AuthSessionStore } from './auth-session-store';
import { FriendshipApi } from './friendship-api';

import type {
  SocialTargetRequest,
} from '../models/friendship';

import {
  isPresenceOnline,
} from '../models/social-presence-batch';

interface PresenceCacheEntry {
  readonly online: boolean;
  readonly expiresAt: number;
}

@Injectable({ providedIn: 'root' })
export class SocialPresenceCache {
  private readonly auth = inject(AuthSessionStore);
  private readonly api = inject(FriendshipApi);

  private readonly ttlMs = 40_000;
  private readonly batchSize = 50;

  private readonly entries = signal<
    ReadonlyMap<string, PresenceCacheEntry>
  >(new Map());

  private generation = -1;
  private revision = 0;

  private queue: Promise<void> = Promise.resolve();

  constructor() {
    effect(() => {
      const generation = this.auth.generation();

      if (this.generation !== generation) {
        this.generation = generation;
        this.revision++;
        this.entries.set(new Map());
      }
    });
  }

  isOnline(publicId: string): boolean {
    const entries = this.entries();

    if (
      !this.auth.isAuthenticated() ||
      this.generation !== this.auth.generation()
    ) {
      return false;
    }

    const entry = entries.get(publicId);

    return entry !== undefined &&
      entry.online &&
      entry.expiresAt > Date.now();
  }

  refresh(
    users: readonly SocialTargetRequest[],
  ): Promise<void> {
    this.ensureSession();

    if (!this.auth.isAuthenticated()) {
      return Promise.resolve();
    }

    const generation = this.auth.generation();
    const revision = this.revision;

    const unique = [
      ...new Map(
        users.map(user => [user.publicId, user]),
      ).values(),
    ];

    const operation = this.queue
      .catch(() => undefined)
      .then(async () => {
        if (!this.isCurrent(generation, revision)) {
          return;
        }

        const now = Date.now();
        const current = new Map(this.entries());

        for (const [id, entry] of current) {
          if (entry.expiresAt <= now) {
            current.delete(id);
          }
        }

        this.entries.set(current);

        const missing = unique.filter(
          user => {
          const entry = current.get(user.publicId);

          return !entry ||
            entry.expiresAt - now <= 15_000;
        },
        );

        for (
          let offset = 0;
          offset < missing.length;
          offset += this.batchSize
        ) {
          if (!this.isCurrent(generation, revision)) {
            return;
          }

          const batch = missing.slice(
            offset,
            offset + this.batchSize,
          );

          try {
            const results = await firstValueFrom(
              this.api.getPresenceBatch(batch),
            );

            if (!this.isCurrent(generation, revision)) {
              return;
            }

            const expiresAt = Date.now() + this.ttlMs;
            const next = new Map(this.entries());

            for (const user of batch) {
              next.set(user.publicId, {
                online: false,
                expiresAt,
              });
            }

            for (const result of results) {
              next.set(result.publicId, {
                online: isPresenceOnline(result.status),
                expiresAt,
              });
            }

            this.entries.set(next);
          } catch {
            if (!this.isCurrent(generation, revision)) {
              return;
            }

            const next = new Map(this.entries());

            for (const user of batch) {
              next.delete(user.publicId);
            }

            this.entries.set(next);
            return;
          }
        }
      });

    this.queue = operation;

    return operation;
  }

  invalidate(): void {
    this.ensureSession();
    this.revision++;
    this.entries.set(new Map());
  }

  private ensureSession(): void {
    const generation = this.auth.generation();

    if (generation !== this.generation) {
      this.generation = generation;
      this.revision++;
      this.entries.set(new Map());
    }
  }

  private isCurrent(
    generation: number,
    revision: number,
  ): boolean {
    return this.auth.isAuthenticated() &&
      this.auth.generation() === generation &&
      this.generation === generation &&
      this.revision === revision;
  }
}