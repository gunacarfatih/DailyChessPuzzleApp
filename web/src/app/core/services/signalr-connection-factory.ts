import {
  inject,
  Injectable,
  Injector,
  runInInjectionContext,
} from '@angular/core';

import {
  SignalREndpoints,
  SignalRHub,
} from '../constants/signalr-endpoints';

import {
  ManagedSignalRConnection,
} from './managed-signalr-connection';

@Injectable({ providedIn: 'root' })
export class SignalRConnectionFactory {
  private readonly injector = inject(Injector);

  private readonly connections =
    new Map<SignalRHub, ManagedSignalRConnection>();

  get(
    hub: Exclude<SignalRHub, 'leaderboard'>,
  ): ManagedSignalRConnection {
    const existing = this.connections.get(hub);

    if (existing) {
      return existing;
    }

    const connection = runInInjectionContext(
      this.injector,
      () => new ManagedSignalRConnection({
        endpoint: SignalREndpoints[hub],
        authenticated: true,
      }),
    );

    this.connections.set(hub, connection);

    return connection;
  }

  async disconnectAuthenticated(): Promise<void> {
    await Promise.all([
      this.connections.get('social')?.disconnect(),
      this.connections.get('battle')?.disconnect(),
    ]);
  }

  async disconnectAll(): Promise<void> {
    await Promise.all(
      [...this.connections.values()].map(
        connection => connection.disconnect(),
      ),
    );
  }
}
