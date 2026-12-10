import { getTranslocoTestingModule } from '../../../core/i18n/transloco-testing';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { of } from 'rxjs';

import { Bonus } from './bonus';
import { WritableSignal } from '@angular/core';
import { BonusSessionStore } from '../../../core/services/bonus-session-store';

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

  type BonusTestState = ReturnType<BonusSessionStore['state']>;

  function setBonusState(
    changes: Partial<BonusTestState>,
  ): void {
    const store = component.game as unknown as {
      internalState: WritableSignal<BonusTestState>;
    };

    store.internalState.update(state => ({
      ...state,
      ...changes,
    }));
  }

  function setCompletedBonus(): void {
    setBonusState({
      phase: 'completed',
      feedback: 'solved',
      puzzle: createActiveBonus({
        isCompleted: true,
        score: 850,
        remainingSeconds: 0,
      }),
    });

    vi.spyOn(component.game, 'result').mockReturnValue({
      isCompleted: true,
      isScoreDepleted: false,
      score: 850,
    } as NonNullable<BonusTestState['result']>);
  }

  it('hides success for guests', () => {
    expect(component.showSuccess()).toBe(false);
  });

  it('shows success after a saved bonus solution', () => {
    setCompletedBonus();

    expect(component.showSuccess()).toBe(true);
  });

  it('does not show success while saving the result', () => {
    setCompletedBonus();
    setBonusState({ phase: 'saving' });

    expect(component.showSuccess()).toBe(false);
  });

  it('does not replay success for a restored result', () => {
    setCompletedBonus();
    setBonusState({ feedback: 'none' });

    expect(component.showSuccess()).toBe(false);
  });

  it('does not show success for an expired bonus', () => {
    setCompletedBonus();
    setBonusState({
      phase: 'expired',
      feedback: 'expired',
    });

    expect(component.showSuccess()).toBe(false);
  });

  it('does not show success for a depleted bonus', () => {
    setCompletedBonus();
    setBonusState({
      phase: 'depleted',
      feedback: 'depleted',
    });

    expect(component.showSuccess()).toBe(false);
  });

  it('does not show success without a saved result', () => {
    setCompletedBonus();

    vi.mocked(component.game.result).mockReturnValue(null);

    expect(component.showSuccess()).toBe(false);
  });

  it('does not replay success after restoring a pending submission', async () => {
    api.getStatus.mockReturnValue(of(createActiveBonus({
      isCompleted: false,
      completedAtUtc: '2026-12-09T10:00:00Z',
      remainingSeconds: 0,
    })));

    api.submit.mockReturnValue(of({
      isCompleted: true,
      isScoreDepleted: false,
      score: 850,
    }));

    await login();

    expect(api.submit).toHaveBeenCalled();
    expect(component.game.phase()).toBe('completed');
    expect(component.game.finalScore()).toBe(850);
    expect(component.game.feedback()).toBe('none');
    expect(component.showSuccess()).toBe(false);
  });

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