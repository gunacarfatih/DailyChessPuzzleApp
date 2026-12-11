import { TestBed } from '@angular/core/testing';

import {
  defer,
  firstValueFrom,
  of,
  Subject,
  throwError,
} from 'rxjs';

import { CookieAuthCoordinator } from './cookie-auth-coordinator';

describe('CookieAuthCoordinator', () => {
  let coordinator: CookieAuthCoordinator;
  let originalLocks: PropertyDescriptor | undefined;

  let queue: Promise<unknown>;
  let lockNames: string[];

  beforeEach(() => {
    queue = Promise.resolve();
    lockNames = [];

    originalLocks = Object.getOwnPropertyDescriptor(
      navigator,
      'locks',
    );

    Object.defineProperty(navigator, 'locks', {
      configurable: true,
      value: {
        request<T>(
          name: string,
          callback: () => Promise<T>,
        ): Promise<T> {
          lockNames.push(name);

          const result = queue.then(callback);

          queue = result.then(
            () => undefined,
            () => undefined,
          );

          return result;
        },
      },
    });

    TestBed.configureTestingModule({});

    coordinator = TestBed.inject(CookieAuthCoordinator);
  });

  afterEach(() => {
    TestBed.resetTestingModule();

    if (originalLocks) {
      Object.defineProperty(
        navigator,
        'locks',
        originalLocks,
      );
    } else {
      Reflect.deleteProperty(navigator, 'locks');
    }
  });

  it('should use the shared authentication lock', async () => {
    const result = await firstValueFrom(
      coordinator.run(() => of('success')),
    );

    expect(result).toBe('success');
    expect(lockNames).toEqual(['checkrix-cookie-auth']);
  });

  it('should serialize concurrent authentication operations', async () => {
    const first = new Subject<string>();
    const events: string[] = [];

    const firstResult = firstValueFrom(
      coordinator.run(() =>
        defer(() => {
          events.push('first-start');
          return first;
        }),
      ),
    );

    const secondResult = firstValueFrom(
      coordinator.run(() =>
        defer(() => {
          events.push('second-start');
          return of('second');
        }),
      ),
    );

    await Promise.resolve();

    expect(events).toEqual(['first-start']);

    first.next('first');
    first.complete();

    expect(await firstResult).toBe('first');
    expect(await secondResult).toBe('second');

    expect(events).toEqual([
      'first-start',
      'second-start',
    ]);
  });

  it('should release the lock after an operation fails', async () => {
    const failure = firstValueFrom(
      coordinator.run(() =>
        throwError(() => new Error('operation failed')),
      ),
    );

    const assertion = expect(failure)
      .rejects.toThrow('operation failed');

    const next = firstValueFrom(
      coordinator.run(() => of('next')),
    );

    await assertion;

    expect(await next).toBe('next');
  });

  it('should fail closed when Web Locks are unavailable', async () => {
    Object.defineProperty(navigator, 'locks', {
      configurable: true,
      value: undefined,
    });

    await expect(
      firstValueFrom(
        coordinator.run(() => of('unexpected')),
      ),
    ).rejects.toMatchObject({
      errorCode: 'AUTH_COOKIE_COORDINATION_UNAVAILABLE',
    });
  });

  it('should validate queued work only after acquiring the lock', async () => {
    const first = new Subject<string>();

    let revision = 1;
    const expectedRevision = revision;

    const pending = firstValueFrom(
      coordinator.run(() => first),
    );

    const stale = firstValueFrom(
      coordinator.run(() =>
        defer(() => {
          if (revision !== expectedRevision) {
            throw new Error('Stale operation');
          }

          return of('unexpected');
        }),
      ),
    );

    const assertion = expect(stale)
      .rejects.toThrow('Stale operation');

    await Promise.resolve();

    revision++;

    first.next('completed');
    first.complete();

    await pending;
    await assertion;
  });
});