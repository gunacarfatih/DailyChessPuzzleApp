import { inject, Injectable } from '@angular/core';

import { AuthSessionStore } from './auth-session-store';
import { AuthSessionChannel } from './auth-session-channel';

export interface AuthOperationContext {
  readonly generation: number;
  readonly revision: string;
}

@Injectable({ providedIn: 'root' })
export class AuthSessionContext {
  private readonly store = inject(AuthSessionStore);
  private readonly channel = inject(AuthSessionChannel);

  capture(): AuthOperationContext {
    this.channel.ensureAvailable();
    this.channel.synchronize();

    return {
      generation: this.store.generation(),
      revision: this.channel.currentRevision(),
    };
  }

  ensureCurrent(context: AuthOperationContext): void {
    this.channel.ensureRevision(context.revision);
    this.store.ensureCurrentGeneration(context.generation);
  }

  notifyChanged(): void {
    this.channel.notifySessionChanged();
  }

  notifyInvalidated(): void {
    this.channel.notifySessionInvalidated();
  }
}