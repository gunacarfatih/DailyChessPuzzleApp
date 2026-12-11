import { LeaderboardApi } from '../../core/services/leaderboard-api';
import {
  createLeaderboardEntry,
  createLeaderboardPeriod,
  createLeaderboardResponse,
} from '../../core/testing/leaderboard-fixture';
import { getTranslocoTestingModule } from '../../core/i18n/transloco-testing';
import { BonusApi } from '../../core/services/bonus-api';
import { createLockedBonus } from '../../core/testing/bonus-response-fixture';
import { of as bonusTestOf } from 'rxjs';
import { provideMockChessboardRenderer } from '../../core/testing/mock-chessboard-renderer';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { Home } from './home';
import { signal } from '@angular/core';
import { Subject, throwError } from 'rxjs';
import { AuthSessionStore } from '../../core/services/auth-session-store';
import { ProfileApi } from '../../core/services/profile-api';
import { ProfileSummary } from '../../core/models/profile-response';
import { createProfileSummary } from '../../core/testing/profile-fixture';

describe('Home', () => {
  const authenticated = signal(false);
  const generation = signal(1);

  const profileApi = {
    getProfile: vi.fn(),
  };

  const leaderboardApi = {
    getLeaderboard: vi.fn(),
  };

  function leaderboardWithScore(score: number) {
    return createLeaderboardResponse({
      allTime: createLeaderboardPeriod({
        period: 'alltime',
        startDate: null,
        endDate: null,
        currentUser: createLeaderboardEntry({
          totalScore: score,
        }),
      }),
    });
  }

  beforeEach(async () => {
    leaderboardApi.getLeaderboard.mockReset();
    leaderboardApi.getLeaderboard.mockReturnValue(
      bonusTestOf(leaderboardWithScore(950)),
    );
    authenticated.set(false);
    generation.set(1);

    profileApi.getProfile.mockReset();
    profileApi.getProfile.mockReturnValue(
      bonusTestOf(createProfileSummary({
        solved: 7,
        currentStreak: 3,
      })),
    );
    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Home],
      providers: [
        { provide: ProfileApi, useValue: profileApi },
        { provide: LeaderboardApi, useValue: leaderboardApi },
        {
          provide: AuthSessionStore,
          useValue: {
            isAuthenticated: authenticated,
            generation,
          },
        },
        {
          provide: BonusApi,
          useValue: {
            getStatus: () => bonusTestOf(createLockedBonus()),
          },
        },
        provideRouter([]),
        provideMockChessboardRenderer(),
      ],
    }).compileComponents();
  });

  it('does not request statistics for guests', async () => {
    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();
    await fixture.whenStable();

    expect(profileApi.getProfile).not.toHaveBeenCalled();
    expect(leaderboardApi.getLeaderboard).not.toHaveBeenCalled();
    expect(
      fixture.nativeElement.querySelector('.statistics a[href="/login"]'),
    ).not.toBeNull();
  });

  it('displays authenticated player statistics', async () => {
    authenticated.set(true);

    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();

    const values = Array.from(
      fixture.nativeElement.querySelectorAll('.statistic-card strong'),
    ).map(element => (element as HTMLElement).textContent?.trim());

    expect(values).toEqual(['950', '7', '3']);
    expect(profileApi.getProfile).toHaveBeenCalledTimes(1);
    expect(leaderboardApi.getLeaderboard).toHaveBeenCalledTimes(1);
    expect(leaderboardApi.getLeaderboard).toHaveBeenCalledWith({
      period: 'alltime',
    });
    expect(
      fixture.nativeElement.querySelector('.statistics a[href="/login"]'),
    ).toBeNull();
  });

  it('clears statistics on logout', async () => {
    authenticated.set(true);

    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();
    await fixture.whenStable();

    authenticated.set(false);
    generation.update(value => value + 1);

    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();

    expect(fixture.componentInstance.profile.summary()).toBeNull();
    expect(
      fixture.nativeElement
        .querySelector('.statistic-card strong')
        ?.textContent?.trim(),
    ).toBe('—');
  });

  it('displays loading while statistics are requested', async () => {
    authenticated.set(true);

    const pending = new Subject<ProfileSummary>();
    profileApi.getProfile.mockReturnValue(pending);

    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector('.statistics [role="status"]'),
    ).not.toBeNull();

    pending.next(createProfileSummary());
    pending.complete();
    await fixture.whenStable();
  });

  it('allows retrying failed statistics requests', async () => {
    authenticated.set(true);

    profileApi.getProfile.mockReturnValueOnce(
      throwError(() => new Error('Request failed')),
    );

    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();

    const retry = fixture.nativeElement.querySelector(
      '.statistics [role="alert"] button',
    );

    expect(retry).not.toBeNull();
    retry.click();

    await fixture.whenStable();
    fixture.detectChanges();

    expect(profileApi.getProfile).toHaveBeenCalledTimes(2);
    expect(fixture.componentInstance.profile.summary()?.solved)
      .toBe(7);
  });

  it('rounds the alltime score like Flutter', async () => {
    authenticated.set(true);

    leaderboardApi.getLeaderboard.mockReturnValue(
      bonusTestOf(leaderboardWithScore(950.75)),
    );

    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();

    expect(
      fixture.nativeElement
        .querySelector('.statistic-card strong')
        ?.textContent?.trim(),
    ).toBe('951');
  });

  it('displays zero when the player has no ranking', async () => {
    authenticated.set(true);

    leaderboardApi.getLeaderboard.mockReturnValue(
      bonusTestOf(createLeaderboardResponse()),
    );

    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();

    expect(
      fixture.nativeElement
        .querySelector('.statistic-card strong')
        ?.textContent?.trim(),
    ).toBe('0');
  });

  it('allows retrying a failed total score request', async () => {
    authenticated.set(true);

    leaderboardApi.getLeaderboard.mockReturnValueOnce(
      throwError(() => new Error('Leaderboard unavailable')),
    );

    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();

    expect(fixture.componentInstance.scoreError()).toBe(true);

    const retry = fixture.nativeElement.querySelector(
      '.statistics [role="alert"] button',
    );

    expect(retry).not.toBeNull();

    retry.click();
    await fixture.whenStable();
    fixture.detectChanges();

    expect(fixture.componentInstance.scoreError()).toBe(false);

    expect(
      fixture.nativeElement
        .querySelector('.statistic-card strong')
        ?.textContent?.trim(),
    ).toBe('950');
  });

  it('should create the home page', () => {
    const fixture = TestBed.createComponent(Home);
    expect(fixture.componentInstance).toBeTruthy();
  });

  it('should render the welcome heading', () => {
    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector('h1').textContent
    ).toContain('Checkrix');
  });

  it('should render the chessboard', () => {
    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector('app-chessboard')
    ).not.toBeNull();
  });

  it('should link to the daily puzzle', () => {
    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector(
        'a[href="/puzzle/daily"]'
      )
    ).not.toBeNull();
  });

  it('should render three statistic cards', () => {
    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();

    expect(
      fixture.nativeElement
        .querySelectorAll('.statistic-card').length
    ).toBe(3);
  });
});