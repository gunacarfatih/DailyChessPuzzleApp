import { TestBed } from '@angular/core/testing';
import { of, throwError, Subject } from 'rxjs';

import { BonusAvailability } from './bonus-availability';
import { BonusApi } from './bonus-api';
import { AuthSessionStore } from './auth-session-store';

import { BonusPuzzleResponse } from '../models/bonus-response';
import { createAuthResponse } from '../testing/auth-response-fixture';

import {
  createBonusStatus,
  createLockedBonus,
  createActiveBonus,
} from '../testing/bonus-response-fixture';

describe('BonusAvailability', () => {
  let service: BonusAvailability;
  let auth: AuthSessionStore;

  const api = { getStatus: vi.fn() };

  beforeEach(() => {
    vi.resetAllMocks();

    api.getStatus.mockReturnValue(of(createBonusStatus()));

    TestBed.configureTestingModule({
      providers: [
        BonusAvailability,
        { provide: BonusApi, useValue: api },
      ],
    });

    service = TestBed.inject(BonusAvailability);
    auth = TestBed.inject(AuthSessionStore);
  });

  function login(): void {
    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );
  }

  it('starts idle', () => {
    expect(service.status()).toBe('idle');
  });

  it('does not query the API for guests', async () => {
    await service.refresh();

    expect(service.status()).toBe('guest');
    expect(api.getStatus).not.toHaveBeenCalled();
    expect(service.targetRoute()).toBe('/login');
  });

  it('identifies a locked bonus', async () => {
    login();

    api.getStatus.mockReturnValue(of(createLockedBonus()));

    await service.refresh();

    expect(service.status()).toBe('locked');
    expect(service.canPlay()).toBe(false);
  });

  it('identifies an available bonus', async () => {
    login();

    await service.refresh();

    expect(service.status()).toBe('available');
    expect(service.canPlay()).toBe(true);
  });

  it('identifies an active bonus', async () => {
    login();

    api.getStatus.mockReturnValue(of(createActiveBonus()));

    await service.refresh();

    expect(service.status()).toBe('active');
    expect(service.canPlay()).toBe(true);
  });

  it('identifies a completed bonus', async () => {
    login();

    api.getStatus.mockReturnValue(of(createActiveBonus({
      isCompleted: true,
    })));

    await service.refresh();

    expect(service.status()).toBe('completed');
    expect(service.isFinished()).toBe(true);
  });

  it('identifies an expired bonus', async () => {
    login();

    api.getStatus.mockReturnValue(of(createActiveBonus({
      isExpired: true,
    })));

    await service.refresh();

    expect(service.status()).toBe('expired');
  });

  it('identifies a depleted bonus', async () => {
    login();

    api.getStatus.mockReturnValue(of(createActiveBonus({
      isScoreDepleted: true,
    })));

    await service.refresh();

    expect(service.status()).toBe('depleted');
  });

  it('handles API errors', async () => {
    login();

    api.getStatus.mockReturnValue(
      throwError(() => new Error('Network error')),
    );

    await service.refresh();

    expect(service.status()).toBe('error');
    expect(service.canPlay()).toBe(false);
  });

  it('blocks duplicate refresh requests', async () => {
    login();

    const response = new Subject<BonusPuzzleResponse>();

    api.getStatus.mockReturnValue(response);

    const pending = service.refresh();

    await service.refresh();

    expect(api.getStatus).toHaveBeenCalledTimes(1);

    response.next(createBonusStatus());

    await pending;
  });

  it('ignores responses after logout', async () => {
    login();

    const response = new Subject<BonusPuzzleResponse>();

    api.getStatus.mockReturnValue(response);

    const pending = service.refresh();

    auth.clearSession();

    response.next(createBonusStatus());

    await pending;

    expect(service.puzzle()).toBeNull();
    expect(service.canPlay()).toBe(false);
  });

  it('clears availability state', async () => {
    login();

    await service.refresh();

    service.clear();

    expect(service.status()).toBe('idle');
    expect(service.puzzle()).toBeNull();
  });
});