import {
  isPracticeStatsResponse,
  isPracticeThemeStatsResponse,
  isPracticeThemeInsightsResponse,
} from './practice-response-validation';

describe('Practice response validation', () => {
  const stats = {
    totalAttempts: 10,
    solvedCount: 8,
    perfectCount: 5,
    skippedCount: 1,
    revealedCount: 1,
    correctMoves: 20,
    wrongMoves: 3,
    hintCount: 2,
    accuracy: 85,
    solveRate: 80,
    averageSolveSeconds: 25,
    totalPracticeSeconds: 250,
  };

  const theme = {
    theme: 'fork',
    attempts: 10,
    solved: 8,
    perfect: 5,
    solveRate: 80,
    accuracy: 85,
  };

  const insights = {
    minimumAttempts: 5,
    eligibleThemeCount: 1,
    hasSufficientData: true,
    strongestThemes: [theme],
    weakestThemes: [],
  };

  it('accepts valid statistics', () => {
    expect(isPracticeStatsResponse(stats)).toBe(true);
  });

  it('rejects negative attempts', () => {
    expect(isPracticeStatsResponse({
      ...stats, totalAttempts: -1,
    })).toBe(false);
  });

  it('rejects fractional move count', () => {
    expect(isPracticeStatsResponse({
      ...stats, correctMoves: 1.5,
    })).toBe(false);
  });

  it('rejects negative hint count', () => {
    expect(isPracticeStatsResponse({
      ...stats, hintCount: -1,
    })).toBe(false);
  });

  it('rejects negative accuracy', () => {
    expect(isPracticeStatsResponse({
      ...stats, accuracy: -1,
    })).toBe(false);
  });

  it('rejects non-finite duration', () => {
    expect(isPracticeStatsResponse({
      ...stats, totalPracticeSeconds: Infinity,
    })).toBe(false);
  });

  it('accepts valid theme statistics', () => {
    expect(isPracticeThemeStatsResponse(theme)).toBe(true);
  });

  it('rejects invalid theme statistics', () => {
    expect(isPracticeThemeStatsResponse({
      ...theme, solved: -1,
    })).toBe(false);
  });

  it('accepts valid theme insights', () => {
    expect(isPracticeThemeInsightsResponse(insights)).toBe(true);
  });

  it('rejects invalid nested theme', () => {
    expect(isPracticeThemeInsightsResponse({
      ...insights,
      strongestThemes: [{ ...theme, attempts: -1 }],
    })).toBe(false);
  });

  it('rejects missing and null responses', () => {
    expect(isPracticeStatsResponse(null)).toBe(false);
    expect(isPracticeStatsResponse({})).toBe(false);
    expect(isPracticeThemeInsightsResponse(undefined)).toBe(false);
  });
});
