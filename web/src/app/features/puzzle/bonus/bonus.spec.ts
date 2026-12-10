import { getTranslocoTestingModule } from '../../../core/i18n/transloco-testing';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { of } from 'rxjs';

import { Bonus } from './bonus';

import { BonusApi } from '../../../core/services/bonus-api';
import { AuthSessionStore } from '../../../core/services/auth-session-store';

import {
  provideMockChessboardRenderer,
} from '../../../core/testing/mock-chessboard-renderer';

import {
  createAuthResponse,
} from '../../../core/testing/auth-response-fixture';

import {
  createBonusStatus,
  createLockedBonus,
  createActiveBonus,
} from '../../../core/testing/bonus-response-fixture';

describe('Bonus', () => {
  let component: Bonus;
  let fixture: ComponentFixture<Bonus>;
  let auth: AuthSessionStore;

  const api = {
    getStatus: vi.fn(),
    start: vi.fn(),
    submitMove: vi.fn(),
    useHint: vi.fn(),
    submit: vi.fn(),
  };

  beforeEach(async () => {
    vi.resetAllMocks();

    api.getStatus.mockReturnValue(of(createBonusStatus()));
    api.start.mockReturnValue(of(createActiveBonus()));

    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Bonus],
      providers: [
        provideRouter([]),
        provideMockChessboardRenderer(),
        { provide: BonusApi, useValue: api },
      ],
    }).compileComponents();

    auth = TestBed.inject(AuthSessionStore);

    fixture = TestBed.createComponent(Bonus);
    component = fixture.componentInstance;

    fixture.detectChanges();
    await fixture.whenStable();
  });

  async function login(): Promise<void> {
    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );

    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
  }

  it('creates the component', () => {
    expect(component).toBeTruthy();
  });

  it('shows the guest state', () => {
    expect(component.game.phase()).toBe('guest');
  });

  it('blocks guest interaction', () => {
    expect(component.canInteract()).toBe(false);
  });

  it('shows the initial five-minute timer', () => {
    expect(component.game.remainingTime()).toBe('05:00');
  });

  it('shows a locked bonus', async () => {
    api.getStatus.mockReturnValue(of(createLockedBonus()));

    await login();

    expect(component.game.phase()).toBe('locked');
  });

  it('shows an available bonus', async () => {
    await login();

    expect(component.game.canStart()).toBe(true);
  });

  it('blocks moves before starting', async () => {
    await login();
    await component.submitMove('e7e5');

    expect(api.submitMove).not.toHaveBeenCalled();
  });

  it('blocks hints during animation', () => {
    component.animating.set(true);

    expect(component.canRequestHint()).toBe(false);
  });

  it('blocks moves during animation', () => {
    component.animating.set(true);

    expect(component.canInteract()).toBe(false);
  });

  it('shows a warning below one minute', async () => {
    api.getStatus.mockReturnValue(of(createActiveBonus({
      remainingSeconds: 50,
    })));

    await login();

    expect(component.timeWarning()).toBe(true);
    expect(component.timeCritical()).toBe(false);
  });

  it('shows a critical warning below 15 seconds', async () => {
    api.getStatus.mockReturnValue(of(createActiveBonus({
      remainingSeconds: 10,
    })));

    await login();

    expect(component.timeCritical()).toBe(true);
  });
});