import {
  getPracticeOutcomeText,
  formatPracticeDuration,
} from './practice-dashboard-utils';

describe('getPracticeOutcomeText', () => {
  it('maps numeric solved outcomes', () => {
    expect(getPracticeOutcomeText(1))
      .toBe('webPracticeOutcomeSolved');
  });

  it('maps named solved outcomes', () => {
    expect(getPracticeOutcomeText('Solved'))
      .toBe('webPracticeOutcomeSolved');
  });

  it('maps numeric skipped outcomes', () => {
    expect(getPracticeOutcomeText(2))
      .toBe('webPracticeOutcomeSkipped');
  });

  it('maps named skipped outcomes', () => {
    expect(getPracticeOutcomeText('Skipped'))
      .toBe('webPracticeOutcomeSkipped');
  });

  it('maps numeric revealed outcomes', () => {
    expect(getPracticeOutcomeText(3))
      .toBe('webPracticeOutcomeRevealed');
  });

  it('maps named revealed outcomes', () => {
    expect(getPracticeOutcomeText('SolutionRevealed'))
      .toBe('webPracticeOutcomeRevealed');
  });

  it('handles unsupported outcomes', () => {
    for (const outcome of [
      0, -1, 999, '', 'Unknown', 'solved', '1',
    ]) {
      expect(getPracticeOutcomeText(outcome))
        .toBe('Bilinmiyor');
    }
  });
});

describe('formatPracticeDuration', () => {
  it('formats zero seconds', () => {
    expect(formatPracticeDuration(0)).toBe('0 sn');
  });

  it('formats durations below one minute', () => {
    expect(formatPracticeDuration(59)).toBe('59 sn');
  });

  it('formats exactly one minute', () => {
    expect(formatPracticeDuration(60)).toBe('1 dk 0 sn');
  });

  it('formats minutes and seconds', () => {
    expect(formatPracticeDuration(125)).toBe('2 dk 5 sn');
  });

  it('formats the final second before one hour', () => {
    expect(formatPracticeDuration(3599))
      .toBe('59 dk 59 sn');
  });

  it('formats exactly one hour', () => {
    expect(formatPracticeDuration(3600))
      .toBe('1 sa 0 dk');
  });

  it('formats multiple hours and minutes', () => {
    expect(formatPracticeDuration(7325))
      .toBe('2 sa 2 dk');
  });

  it('floors fractional seconds', () => {
    expect(formatPracticeDuration(59.9)).toBe('59 sn');
    expect(formatPracticeDuration(60.9)).toBe('1 dk 0 sn');
  });

  it('rejects negative and non-finite durations', () => {
    for (const value of [
      -1, -0.1, NaN, Infinity, -Infinity,
    ]) {
      expect(formatPracticeDuration(value)).toBe('—');
    }
  });
});
