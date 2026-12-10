import { getTranslocoTestingModule } from '../../../core/i18n/transloco-testing';
import { BonusApi } from '../../../core/services/bonus-api';
import { createLockedBonus } from '../../../core/testing/bonus-response-fixture';
import { of as bonusTestOf } from 'rxjs';
import { provideMockChessboardRenderer } from '../../../core/testing/mock-chessboard-renderer';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Daily } from './daily';
import { WritableSignal } from '@angular/core';
import { PuzzleState } from '../../../core/models/puzzle-state';

describe('Daily', () => {
  let component: Daily;
  let fixture: ComponentFixture<Daily>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Daily],
      providers: [
        {
          provide: BonusApi,
          useValue: {
            getStatus: () => bonusTestOf(createLockedBonus()),
          },
        },provideMockChessboardRenderer()],
    }).compileComponents();

    fixture = TestBed.createComponent(Daily);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  function setSuccessState(
    phase: PuzzleState['phase'],
    feedback: PuzzleState['feedback'],
    score: number | null,
  ): void {
    const store = component.game as unknown as {
      internalState: WritableSignal<PuzzleState>;
    };

    store.internalState.update(state => ({
      ...state,
      phase,
      feedback,
    }));

    vi.spyOn(component.game, 'finalScore')
      .mockReturnValue(score);
  }

  it('hides success before starting', () => {
    expect(component.showSuccess()).toBe(false);
  });

  it('shows success after a confirmed solution', () => {
    setSuccessState('solved', 'solved', 850);

    expect(component.showSuccess()).toBe(true);
  });

  it('waits for the final move animation', () => {
    setSuccessState('solved', 'solved', 850);

    component.animating.set(true);
    expect(component.showSuccess()).toBe(false);

    component.animating.set(false);
    expect(component.showSuccess()).toBe(true);
  });

  it('does not replay success for a restored solution', () => {
    setSuccessState('solved', 'none', 850);

    expect(component.showSuccess()).toBe(false);
  });

  it('does not show success when score is depleted', () => {
    setSuccessState('depleted', 'depleted', 0);

    expect(component.showSuccess()).toBe(false);
  });

  it('does not show success without a final score', () => {
    setSuccessState('solved', 'solved', null);

    expect(component.showSuccess()).toBe(false);
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

  it('should display the initial score placeholder', () => {
    expect(component.displayedScore()).toBe('—');
  });

  it('should display zero elapsed time initially', () => {
    expect(component.elapsedTime()).toBe('00:00');
  });

  it('should disable interaction before starting', () => {
    expect(component.canInteract()).toBe(false);
  });

  it('should disable interaction during animation', () => {
    vi.spyOn(component.game, 'canMove').mockReturnValue(true);

    component.animating.set(true);

    expect(component.canInteract()).toBe(false);
  });

  it('should disable hints during animation', () => {
    component.animating.set(true);

    expect(component.canRequestHint()).toBe(false);
  });

  it('should not request hints during animation', () => {
    const spy = vi.spyOn(component.game, 'useHint');

    component.animating.set(true);
    component.useHint();

    expect(spy).not.toHaveBeenCalled();
  });

  it('should not reset during animation', () => {
    const spy = vi.spyOn(component.game, 'reset');

    component.animating.set(true);
    component.reset();

    expect(spy).not.toHaveBeenCalled();
  });

  it('should reject moves before the game starts', async () => {
    const spy = vi.spyOn(component.game, 'submitMove');

    await component.submitMove('e2e4');

    expect(spy).not.toHaveBeenCalled();
  });
});
