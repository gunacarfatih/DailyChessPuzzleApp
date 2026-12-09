import {
  isProfileAchievement,
  isProfileSummary,
  isProfileHistoryItem,
  isProfileHistoryResponse,
  isProfileWatchData,
  isPerfectAttempt,
  getProfileThemes,
  getProfileMoves,
} from './profile-response';

import {
  createProfileAchievement,
  createProfileSummary,
  createProfileHistoryItem,
  createProfileHistory,
  createProfileWatch,
} from '../testing/profile-fixture';

describe('Profile response validation', () => {
  it('accepts a valid profile summary', () => {
    expect(isProfileSummary(createProfileSummary())).toBe(true);
  });

  it.each([null, undefined, [], {}, 'invalid', 123])(
    'rejects invalid profile: %s',
    value => {
      expect(isProfileSummary(value)).toBe(false);
    },
  );

  it.each([-1, NaN, Infinity, 1.5])(
    'rejects invalid XP: %s',
    xp => {
      expect(isProfileSummary(
        createProfileSummary({ xp }),
      )).toBe(false);
    },
  );

  it.each([-0.1, 1.1, NaN, Infinity])(
    'rejects invalid level progress: %s',
    levelProgress => {
      expect(isProfileSummary(
        createProfileSummary({ levelProgress }),
      )).toBe(false);
    },
  );

  it('rejects level zero', () => {
    expect(isProfileSummary(
      createProfileSummary({ level: 0 }),
    )).toBe(false);
  });

  it('accepts a new player with no achievements', () => {
    expect(isProfileSummary(
      createProfileSummary({
        xp: 0,
        levelProgress: 0,
        solved: 0,
        dailySolved: 0,
        currentStreak: 0,
        bestStreak: 0,
        perfect: 0,
        noHint: 0,
        noWrong: 0,
        averageSeconds: 0,
        achievements: [],
        achievementCount: 0,
      }),
    )).toBe(true);
  });

  it('rejects mismatched achievement count', () => {
    expect(isProfileSummary(
      createProfileSummary({ achievementCount: 100 }),
    )).toBe(false);
  });

  it('rejects duplicate achievements', () => {
    const achievement = createProfileAchievement();

    expect(isProfileSummary(
      createProfileSummary({
        achievements: [achievement, achievement],
        achievementCount: 2,
      }),
    )).toBe(false);
  });

  it('accepts an unlocked achievement', () => {
    expect(isProfileAchievement(
      createProfileAchievement(),
    )).toBe(true);
  });

  it('accepts a locked achievement', () => {
    expect(isProfileAchievement(
      createProfileAchievement({
        unlocked: false,
        progress: 0,
        unlockedAtUtc: null,
      }),
    )).toBe(true);
  });

  it('rejects progress above the goal', () => {
    expect(isProfileAchievement(
      createProfileAchievement({ progress: 2 }),
    )).toBe(false);
  });

  it('rejects a zero goal', () => {
    expect(isProfileAchievement(
      createProfileAchievement({ goal: 0 }),
    )).toBe(false);
  });

  it('rejects unlocked achievement without date', () => {
    expect(isProfileAchievement(
      createProfileAchievement({ unlockedAtUtc: null }),
    )).toBe(false);
  });

  it('rejects locked achievement with unlock date', () => {
    expect(isProfileAchievement(
      createProfileAchievement({ unlocked: false }),
    )).toBe(false);
  });

  it('accepts daily history', () => {
    expect(isProfileHistoryItem(
      createProfileHistoryItem(),
    )).toBe(true);
  });

  it('accepts bonus history', () => {
    expect(isProfileHistoryItem(
      createProfileHistoryItem({ kind: 'bonus' }),
    )).toBe(true);
  });

  it('accepts decimal scores', () => {
    expect(isProfileHistoryItem(
      createProfileHistoryItem({ score: 950.25 }),
    )).toBe(true);
  });

  it('accepts depleted attempts', () => {
    expect(isProfileHistoryItem(
      createProfileHistoryItem({
        isSolved: false,
        isScoreDepleted: true,
        score: 0,
        xp: 0,
      }),
    )).toBe(true);
  });

  it('rejects contradictory attempt status', () => {
    expect(isProfileHistoryItem(
      createProfileHistoryItem({
        isSolved: true,
        isScoreDepleted: true,
      }),
    )).toBe(false);
  });

  it.each([
    '2026-02-30',
    '2026-13-01',
    '0000-01-01',
    'invalid',
  ])('rejects invalid history date: %s', playedOn => {
    expect(isProfileHistoryItem(
      createProfileHistoryItem({ playedOn }),
    )).toBe(false);
  });

  it('rejects negative score', () => {
    expect(isProfileHistoryItem(
      createProfileHistoryItem({ score: -1 }),
    )).toBe(false);
  });

  it('rejects negative wrong moves', () => {
    expect(isProfileHistoryItem(
      createProfileHistoryItem({ wrongMoves: -1 }),
    )).toBe(false);
  });

  it('recognizes perfect attempts', () => {
    expect(isPerfectAttempt(
      createProfileHistoryItem(),
    )).toBe(true);
  });

  it('does not classify hinted attempts as perfect', () => {
    expect(isPerfectAttempt(
      createProfileHistoryItem({
        usedHint: true,
        hintCount: 1,
      }),
    )).toBe(false);
  });

  it('does not classify wrong moves as perfect', () => {
    expect(isPerfectAttempt(
      createProfileHistoryItem({ wrongMoves: 1 }),
    )).toBe(false);
  });

  it('does not classify depleted attempts as perfect', () => {
    expect(isPerfectAttempt(
      createProfileHistoryItem({
        isSolved: false,
        isScoreDepleted: true,
      }),
    )).toBe(false);
  });

  it('accepts a history page', () => {
    expect(isProfileHistoryResponse(
      createProfileHistory(),
    )).toBe(true);
  });

  it('accepts empty history', () => {
    expect(isProfileHistoryResponse(
      createProfileHistory({ items: [], total: 0 }),
    )).toBe(true);
  });

  it('rejects duplicate history IDs', () => {
    expect(isProfileHistoryResponse(
      createProfileHistory({
        items: [
          createProfileHistoryItem(),
          createProfileHistoryItem(),
        ],
        total: 2,
      }),
    )).toBe(false);
  });

  it('rejects invalid history page', () => {
    expect(isProfileHistoryResponse(
      createProfileHistory({ page: 0 }),
    )).toBe(false);
  });

  it('rejects invalid history page size', () => {
    expect(isProfileHistoryResponse(
      createProfileHistory({ pageSize: 51 }),
    )).toBe(false);
  });

  it('rejects history larger than its total', () => {
    expect(isProfileHistoryResponse(
      createProfileHistory({ total: 0 }),
    )).toBe(false);
  });

  it('accepts watch data', () => {
    expect(isProfileWatchData(
      createProfileWatch(),
    )).toBe(true);
  });

  it('rejects empty FEN', () => {
    expect(isProfileWatchData(
      createProfileWatch({ fen: '' }),
    )).toBe(false);
  });

  it('rejects empty moves', () => {
    expect(isProfileWatchData(
      createProfileWatch({ moves: '  ' }),
    )).toBe(false);
  });

  it('splits themes by whitespace', () => {
    expect(getProfileThemes(' fork   mate ')).toEqual([
      'fork', 'mate',
    ]);
  });

  it('splits moves by whitespace', () => {
    expect(getProfileMoves(' e2e4  e7e5 ')).toEqual([
      'e2e4', 'e7e5',
    ]);
  });

  it('returns an empty list for empty themes', () => {
    expect(getProfileThemes(' ')).toEqual([]);
  });
});