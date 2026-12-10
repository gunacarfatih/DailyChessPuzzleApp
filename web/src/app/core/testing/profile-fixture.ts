import {
  ProfileAchievement,
  ProfileSummary,
  ProfileHistoryItem,
  ProfileHistoryResponse,
  ProfileWatchData,
} from '../models/profile-response';

export function createProfileAchievement(
  overrides: Partial<ProfileAchievement> = {},
): ProfileAchievement {
  return {
    id: 'first_solve',
    title: 'First Solve',
    description: 'Solve your first puzzle.',
    unlocked: true,
    progress: 1,
    goal: 1,
    unlockedAtUtc: '2026-12-09T10:00:00Z',
    ...overrides,
  };
}

export function createProfileSummary(
  overrides: Partial<ProfileSummary> = {},
): ProfileSummary {
  return {
    xp: 150,
    level: 1,
    rank: 'Bronze',
    currentStreak: 1,
    bestStreak: 1,
    solved: 1,
    dailySolved: 1,
    bonusSolved: 0,
    perfect: 1,
    noHint: 1,
    noWrong: 1,
    hardSolved: 0,
    averageSeconds: 20,
    averageWrongMoves: 0,
    levelProgress: 0.75,
    achievements: [
      createProfileAchievement(),
      createProfileAchievement({
        id: 'daily_10',
        title: 'Daily 10',
        description: 'Solve 10 daily puzzles.',
        unlocked: false,
        progress: 1,
        goal: 10,
        unlockedAtUtc: null,
      }),
    ],
    achievementCount: 2,
    ...overrides,
  };
}

export function createProfileHistoryItem(
  overrides: Partial<ProfileHistoryItem> = {},
): ProfileHistoryItem {
  return {
    id: 1,
    puzzleId: 100,
    playedOn: '2026-12-09',
    submittedAtUtc: '2026-12-09T10:00:00Z',
    seconds: 20,
    wrongMoves: 0,
    usedHint: false,
    hintCount: 0,
    isScoreDepleted: false,
    isSolved: true,
    score: 950,
    rating: 1500,
    themes: 'fork middlegame',
    kind: 'daily',
    xp: 150,
    ...overrides,
  };
}

export function createProfileHistory(
  overrides: Partial<ProfileHistoryResponse> = {},
): ProfileHistoryResponse {
  return {
    page: 1,
    pageSize: 20,
    total: 1,
    items: [createProfileHistoryItem()],
    ...overrides,
  };
}

export const WATCH_START_FEN =
  'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

export function createProfileWatch(
  overrides: Partial<ProfileWatchData> = {},
): ProfileWatchData {
  return {
    id: 1,
    puzzleId: 100,
    fen: WATCH_START_FEN,
    moves: 'e2e4 e7e5 g1f3 b8c6',
    rating: 1500,
    themes: 'opening',
    playedOn: '2026-12-09',
    submittedAtUtc: '2026-12-09T10:00:00Z',
    ...overrides,
  };
}