import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { AuthSessionStore } from './auth-session-store';
import { FeatureStoreScope } from './feature-store-scope';

describe('FeatureStoreScope', () => {
  let scope: FeatureStoreScope;

  const generation = signal(1);
  const authenticated = signal(true);

  beforeEach(() => {
    generation.set(1);
    authenticated.set(true);

    TestBed.configureTestingModule({
      providers: [
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
          },
        },
      ],
    });

    scope = TestBed.runInInjectionContext(
      () => new FeatureStoreScope(),
    );
  });

  it('recognizes current request', () => {
    const token = scope.begin('load');
    expect(scope.isCurrent(token)).toBe(true);
  });

  it('invalidates older request for the same key', () => {
    const first = scope.begin('load');
    const second = scope.begin('load');

    expect(scope.isCurrent(first)).toBe(false);
    expect(scope.isCurrent(second)).toBe(true);
  });

  it('keeps independent request keys current', () => {
    const first = scope.begin('first');
    const second = scope.begin('second');

    expect(scope.isCurrent(first)).toBe(true);
    expect(scope.isCurrent(second)).toBe(true);
  });

  it('prevents concurrent exclusive operations', () => {
    const first = scope.tryBeginExclusive('move');

    expect(first).not.toBeNull();
    expect(scope.tryBeginExclusive('move')).toBeNull();
  });

  it('releases exclusive operation after completion', () => {
    const first = scope.tryBeginExclusive('move')!;

    scope.finish(first);

    expect(scope.tryBeginExclusive('move')).not.toBeNull();
  });

  it('does not finish a newer request with an old token', () => {
    const first = scope.begin('load');
    const second = scope.begin('load');

    scope.finish(first);

    expect(scope.isCurrent(second)).toBe(true);
  });

  it('invalidates requests after account generation changes', () => {
    const token = scope.begin('load');

    generation.set(2);

    expect(scope.isCurrent(token)).toBe(false);
  });

  it('releases old account locks when synchronizing', () => {
    scope.tryBeginExclusive('move');

    generation.set(2);

    expect(scope.tryBeginExclusive('move')).not.toBeNull();
  });

  it('invalidates captured context after reset', () => {
    const context = scope.captureContext();

    scope.reset();

    expect(scope.isContextCurrent(context)).toBe(false);
  });

  it('invalidates context after account change', () => {
    const context = scope.captureContext();

    generation.set(2);

    expect(scope.isContextCurrent(context)).toBe(false);
  });

  it('invalidates selected request', () => {
    const token = scope.begin('load');

    scope.invalidate('load');

    expect(scope.isCurrent(token)).toBe(false);
  });

  it('reflects authentication state', () => {
    expect(scope.authenticated()).toBe(true);

    authenticated.set(false);

    expect(scope.authenticated()).toBe(false);
  });
});
