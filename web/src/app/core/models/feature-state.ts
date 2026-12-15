import type { ApiError } from './api-error';

export type FeaturePhase =
  | 'idle'
  | 'loading'
  | 'ready'
  | 'error';

export interface FeatureResourceState<T> {
  readonly data: T | null;
  readonly phase: FeaturePhase;
  readonly error: ApiError | null;
}

export interface FeatureRequestToken {
  readonly generation: number;
  readonly epoch: number;
  readonly sequence: number;
  readonly key: string;
}

export function createFeatureResourceState<T>():
  FeatureResourceState<T> {
  return {
    data: null,
    phase: 'idle',
    error: null,
  };
}
