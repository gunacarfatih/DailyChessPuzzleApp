import { getTranslocoTestingModule } from '../../core/i18n/transloco-testing';
import { signal } from '@angular/core';

import {
  ComponentFixture,
  TestBed,
} from '@angular/core/testing';

import { provideRouter } from '@angular/router';
import { of } from 'rxjs';

import { Profile } from './profile';

import {
  ProfileApi,
} from '../../core/services/profile-api';

import {
  AuthSessionStore,
} from '../../core/services/auth-session-store';

import {
  createProfileSummary,
  createProfileHistory,
  createProfileWatch,
} from '../../core/testing/profile-fixture';

describe('Profile', () => {
  let fixture: ComponentFixture<Profile>;
  let component: Profile;

  const authenticated = signal(true);
  const generation = signal(1);
  const username = signal<string | null>('TestPlayer');

  const api = {
    getProfile: vi.fn(),
    getHistory: vi.fn(),
    getWatchData: vi.fn(),
  };

  beforeEach(async () => {
    authenticated.set(true);
    generation.set(1);
    username.set('TestPlayer');

    vi.resetAllMocks();

    api.getProfile.mockReturnValue(
      of(createProfileSummary()),
    );

    api.getHistory.mockReturnValue(
      of(createProfileHistory()),
    );

    api.getWatchData.mockReturnValue(
      of(createProfileWatch()),
    );

    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Profile],
      providers: [
        provideRouter([]),
        { provide: ProfileApi, useValue: api },
        {
          provide: AuthSessionStore,
          useValue: {
            isAuthenticated: authenticated,
            generation,
            username,
            firstName: signal('Test'),
            lastName: signal('User'),
            email: signal('test@example.com'),
          },
        },
      ],
    }).compileComponents();

    fixture = TestBed.createComponent(Profile);
    component = fixture.componentInstance;

    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
  });

  it('creates the profile page', () => {
    expect(component).toBeTruthy();
  });

  it('displays the username', () => {
    expect(fixture.nativeElement.textContent).toContain(
      'TestPlayer',
    );
  });

  it('uses full name when username is missing', () => {
    username.set(null);

    expect(component.displayName()).toBe('Test User');
  });

  it('displays XP', () => {
    expect(fixture.nativeElement.textContent).toContain(
      '150 XP',
    );
  });

  it('displays the translated rank', () => {
    expect(fixture.nativeElement.textContent).toContain(
      'Bronz',
    );
  });

  it('starts with collapsed sections', () => {
    expect(component.sections()).toEqual({
      statistics: false,
      achievements: false,
      history: false,
    });
  });

  it('toggles the statistics section', () => {
    component.toggleSection('statistics');

    expect(component.sections().statistics).toBe(true);

    component.toggleSection('statistics');

    expect(component.sections().statistics).toBe(false);
  });

  it('provides nine statistics', () => {
    expect(component.statistics()).toHaveLength(9);
  });

  it('filters unlocked achievements', () => {
    component.selectAchievementFilter('unlocked');

    expect(component.visibleAchievements()).toHaveLength(1);
    expect(component.visibleAchievements()[0].unlocked).toBe(true);
  });

  it('filters locked achievements', () => {
    component.selectAchievementFilter('locked');

    expect(component.visibleAchievements()).toHaveLength(1);
    expect(component.visibleAchievements()[0].unlocked).toBe(false);
  });

  it('does not load history until requested', () => {
    expect(api.getHistory).not.toHaveBeenCalled();
  });

  it('loads history when opened', async () => {
    component.toggleSection('history');

    await fixture.whenStable();

    expect(component.store.history()).toHaveLength(1);
  });

  it('selects a known history attempt', async () => {
    await component.store.loadHistory();

    component.openWatch(1);

    expect(component.selectedAttempt()).toBe(1);
  });

  it('rejects an unknown history attempt', () => {
    component.openWatch(999);

    expect(component.selectedAttempt()).toBeNull();
  });

  it('closes the watch view', async () => {
    await component.store.loadHistory();

    component.openWatch(1);
    component.closeWatch();

    expect(component.selectedAttempt()).toBeNull();
  });

  it('resets sections on session change', async () => {
    component.toggleSection('statistics');

    generation.update(value => value + 1);

    fixture.detectChanges();
    await fixture.whenStable();

    expect(component.sections().statistics).toBe(false);
  });

  it('displays the guest state after logout', async () => {
    authenticated.set(false);
    generation.update(value => value + 1);

    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();

    expect(fixture.nativeElement.textContent).toContain(
      'Misafir oyuncu',
    );

    expect(component.store.summary()).toBeNull();
  });
});