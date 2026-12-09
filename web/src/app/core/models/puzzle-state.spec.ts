import {
  createInitialPuzzleState,
  resolvePuzzlePhase,
} from './puzzle-state';

import {
  createPuzzleSession,
} from '../testing/puzzle-response-fixture';

describe('PuzzleState', () => {
  it('should create an empty initial state', () => {
    const state = createInitialPuzzleState();

    expect(state.phase).toBe('idle');
    expect(state.session).toBeNull();
    expect(state.today).toBeNull();
    expect(state.error).toBeNull();
    expect(state.pendingOperation).toBeNull();
    expect(state.hintVisible).toBe(false);
  });

  it('should resolve an active session', () => {
    expect(
      resolvePuzzlePhase(createPuzzleSession()),
    ).toBe('ready');
  });

  it('should resolve a solved session', () => {
    expect(
      resolvePuzzlePhase(createPuzzleSession({
        isSolved: true,
        isCompleted: true,
      })),
    ).toBe('solved');
  });

  it('should resolve a depleted session', () => {
    expect(
      resolvePuzzlePhase(createPuzzleSession({
        isScoreDepleted: true,
        isCompleted: true,
      })),
    ).toBe('depleted');
  });

  it('should resolve a completed session', () => {
    expect(
      resolvePuzzlePhase(createPuzzleSession({
        isCompleted: true,
      })),
    ).toBe('completed');
  });

  it('should prioritize score depletion', () => {
    expect(
      resolvePuzzlePhase(createPuzzleSession({
        isSolved: true,
        isScoreDepleted: true,
        isCompleted: true,
      })),
    ).toBe('depleted');
  });
});