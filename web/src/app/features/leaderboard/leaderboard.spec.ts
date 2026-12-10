import { getTranslocoTestingModule } from '../../core/i18n/transloco-testing';
import {
  ComponentFixture,
  TestBed,
} from '@angular/core/testing';

import { signal } from '@angular/core';
import { provideRouter } from '@angular/router';
import { of, Subject } from 'rxjs';

import { Leaderboard } from './leaderboard';

import {
  LeaderboardApi,
} from '../../core/services/leaderboard-api';

import {
  LeaderboardSignalr,
  LeaderboardConnectionStatus,
  LeaderboardUpdate,
} from '../../core/services/leaderboard-signalr';

import {
  LeaderboardPreferences,
} from '../../core/services/leaderboard-preferences';

import {
  createLeaderboardResponse,
  createLeaderboardEntry,
  createLeaderboardPeriod,
} from '../../core/testing/leaderboard-fixture';

describe('Leaderboard', () => {
  let component: Leaderboard;
  let fixture: ComponentFixture<Leaderboard>;

  const status = signal<LeaderboardConnectionStatus>(
    'disconnected',
  );

  let updates: Subject<LeaderboardUpdate>;
  let reconnected: Subject<void>;

  const connect = vi.fn();
  const getLeaderboard = vi.fn();

  beforeEach(async () => {
    vi.resetAllMocks();

    status.set('disconnected');

    updates = new Subject<LeaderboardUpdate>();
    reconnected = new Subject<void>();

    connect.mockResolvedValue(undefined);

    getLeaderboard.mockReturnValue(
      of(createLeaderboardResponse()),
    );

    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Leaderboard],
      providers: [
        provideRouter([]),
        {
          provide: LeaderboardApi,
          useValue: { getLeaderboard },
        },
        {
          provide: LeaderboardPreferences,
          useValue: {
            load: () => ({
              period: 'daily',
              country: null,
            }),
            save: vi.fn(),
          },
        },
      ],
    })
      .overrideComponent(Leaderboard, {
        remove: {
          providers: [LeaderboardSignalr],
        },
        add: {
          providers: [{
            provide: LeaderboardSignalr,
            useValue: {
              status,
              connect,
              setCountry: vi.fn().mockResolvedValue(undefined),
              updates$: updates.asObservable(),
              reconnected$: reconnected.asObservable(),
            },
          }],
        },
      })
      .compileComponents();

    fixture = TestBed.createComponent(Leaderboard);
    component = fixture.componentInstance;

    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
  });

  afterEach(() => {
    fixture.destroy();
    updates.complete();
    reconnected.complete();
  });

  it('creates the component', () => {
    expect(component).toBeTruthy();
  });

  it('displays all four periods', () => {
    expect(component.periods).toHaveLength(4);
  });

  it('displays all country options', () => {
    expect(component.countries()).toHaveLength(249);
  });

  it('renders real response data', () => {
    expect(fixture.nativeElement.textContent)
      .toContain('TestPlayer');
  });

  it('shows the guest login card', () => {
    expect(fixture.nativeElement.querySelector('.guest-card'))
      .not.toBeNull();
  });

  it('changes the selected period', () => {
    component.selectPeriod('weekly');

    expect(component.store.period()).toBe('weekly');
  });

  it('changes the country filter', () => {
    const select = fixture.nativeElement.querySelector(
      'select',
    ) as HTMLSelectElement;

    select.value = 'TR';

    select.dispatchEvent(new Event('change'));

    expect(component.store.country()).toBe('TR');
  });

  it('connects to SignalR on initialization', () => {
    expect(connect).toHaveBeenCalled();
  });

  it('shows connected status', () => {
    status.set('connected');

    expect(component.connectionText()).toBe('Canlı');
  });

  it('shows reconnecting status', () => {
    status.set('reconnecting');

    expect(component.connectionText())
      .toBe('Yeniden bağlanıyor');
  });

  it('supports manual reconnect', () => {
    connect.mockClear();

    component.reconnect();

    expect(connect).toHaveBeenCalledTimes(1);
  });

  it('schedules refresh after a live update', () => {
    const refresh = vi.spyOn(
      component.store,
      'scheduleRefresh',
    ).mockImplementation(() => undefined);

    updates.next({
      period: 'daily',
      periodKey: '2026-12-09',
    });

    expect(refresh).toHaveBeenCalledTimes(1);
  });

  it('schedules refresh after reconnect', () => {
    const refresh = vi.spyOn(
      component.store,
      'scheduleRefresh',
    ).mockImplementation(() => undefined);

    reconnected.next();

    expect(refresh).toHaveBeenCalledTimes(1);
  });

  async function setRankings(
    rankings: ReturnType<typeof createLeaderboardEntry>[],
  ): Promise<void> {
    getLeaderboard.mockReturnValue(
      of(createLeaderboardResponse({
        daily: createLeaderboardPeriod({ rankings }),
      })),
    );

    await component.store.refresh();
    fixture.detectChanges();
  }

  it('selects the first player of each podium rank', async () => {
    const entries = [
      createLeaderboardEntry({ rank: 1, publicId: 'a' }),
      createLeaderboardEntry({ rank: 2, publicId: 'b' }),
      createLeaderboardEntry({ rank: 3, publicId: 'c' }),
      createLeaderboardEntry({ rank: 4, publicId: 'd' }),
    ];

    await setRankings(entries);

    expect(component.podium().map(e => e.publicId))
      .toEqual(['a', 'b', 'c']);

    expect(component.remainingRankings().map(e => e.publicId))
      .toEqual(['d']);
  });

  it('keeps tied players in the remaining rankings', async () => {
    const entries = [
      createLeaderboardEntry({ rank: 1, publicId: 'a' }),
      createLeaderboardEntry({ rank: 1, publicId: 'b' }),
      createLeaderboardEntry({ rank: 3, publicId: 'c' }),
    ];

    await setRankings(entries);

    expect(component.podium().map(e => e.publicId))
      .toEqual(['a', 'c']);

    expect(component.remainingRankings().map(e => e.publicId))
      .toEqual(['b']);
  });

  it('supports a single podium player', async () => {
    await setRankings([createLeaderboardEntry()]);

    expect(component.podium()).toHaveLength(1);
    expect(component.remainingRankings()).toHaveLength(0);
  });

  it('does not create fictional podium players', async () => {
    await setRankings([]);

    expect(component.podium()).toEqual([]);
    expect(component.remainingRankings()).toEqual([]);
  });

  it('renders the first ranked player on the podium', () => {
    expect(
      fixture.nativeElement.querySelector('.podium-first'),
    ).not.toBeNull();

    expect(
      fixture.nativeElement.querySelector('.podium-name')
        ?.textContent,
    ).toContain('TestPlayer');
  });

  it('formats player initials', () => {
    expect(component.initials('TestPlayer')).toBe('TE');
  });

  it('handles empty player initials', () => {
    expect(component.initials('')).toBe('?');
  });
});