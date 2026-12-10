import { TestBed } from '@angular/core/testing';
import { LeaderboardPreferences } from './leaderboard-preferences';

describe('LeaderboardPreferences', () => {
  let service: LeaderboardPreferences;

  const key = 'checkrix-leaderboard-preferences';

  beforeEach(() => {
    localStorage.removeItem(key);

    TestBed.configureTestingModule({});

    service = TestBed.inject(LeaderboardPreferences);
  });

  afterEach(() => {
    localStorage.removeItem(key);
    vi.restoreAllMocks();
  });

  it('returns default preferences', () => {
    expect(service.load()).toEqual({
      period: 'daily',
      country: null,
    });
  });

  it('saves the selected period', () => {
    service.save({
      period: 'weekly',
      country: null,
    });

    expect(service.load().period).toBe('weekly');
  });

  it('saves the selected country', () => {
    service.save({
      period: 'monthly',
      country: 'TR',
    });

    expect(service.load()).toEqual({
      period: 'monthly',
      country: 'TR',
    });
  });

  it('normalizes saved country codes', () => {
    service.save({
      period: 'daily',
      country: ' de ',
    });

    expect(service.load().country).toBe('DE');
  });

  it('rejects invalid stored periods', () => {
    localStorage.setItem(key, JSON.stringify({
      period: 'invalid',
      country: 'TR',
    }));

    expect(service.load().period).toBe('daily');
  });

  it('rejects invalid stored countries', () => {
    localStorage.setItem(key, JSON.stringify({
      period: 'weekly',
      country: 'ZZ',
    }));

    expect(service.load().country).toBeNull();
  });

  it('handles corrupted JSON', () => {
    localStorage.setItem(key, '{invalid');

    expect(service.load()).toEqual({
      period: 'daily',
      country: null,
    });
  });

  it('handles a null stored value', () => {
    localStorage.setItem(key, 'null');

    expect(service.load().period).toBe('daily');
  });

  it('handles non-string country values', () => {
    localStorage.setItem(key, JSON.stringify({
      period: 'daily',
      country: 123,
    }));

    expect(service.load().country).toBeNull();
  });

  it('handles storage read errors', () => {
    vi.spyOn(Storage.prototype, 'getItem')
      .mockImplementation(() => {
        throw new Error('Storage unavailable');
      });

    expect(service.load().period).toBe('daily');
  });

  it('handles storage write errors', () => {
    vi.spyOn(Storage.prototype, 'setItem')
      .mockImplementation(() => {
        throw new Error('Storage unavailable');
      });

    expect(() => service.save({
      period: 'weekly',
      country: 'TR',
    })).not.toThrow();
  });

  it('clears preferences', () => {
    service.save({
      period: 'alltime',
      country: 'US',
    });

    service.clear();

    expect(service.load()).toEqual({
      period: 'daily',
      country: null,
    });
  });
});