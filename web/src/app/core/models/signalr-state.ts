export type SignalRConnectionPhase =
  | 'disconnected'
  | 'connecting'
  | 'connected'
  | 'reconnecting'
  | 'error';

export interface SignalRConnectionState {
  readonly phase: SignalRConnectionPhase;
  readonly error: string | null;
}

export interface SignalRConnectionOptions {
  readonly endpoint: string;
  readonly authenticated: boolean;
}

export function createSignalRConnectionState():
  SignalRConnectionState {
  return {
    phase: 'disconnected',
    error: null,
  };
}
