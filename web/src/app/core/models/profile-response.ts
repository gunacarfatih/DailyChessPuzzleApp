export interface ProfileAchievement {
  readonly id: string;
  readonly title: string;
  readonly description: string;
  readonly unlocked: boolean;
  readonly progress: number;
  readonly goal: number;
  readonly unlockedAtUtc: string | null;
}

export interface ProfileSummary {
  readonly xp: number;
  readonly level: number;
  readonly rank: string;

  readonly currentStreak: number;
  readonly bestStreak: number;

  readonly solved: number;
  readonly dailySolved: number;
  readonly bonusSolved: number;

  readonly perfect: number;
  readonly noHint: number;
  readonly noWrong: number;
  readonly hardSolved: number;

  readonly averageSeconds: number;
  readonly averageWrongMoves: number;

  readonly levelProgress: number;

  readonly achievements: readonly ProfileAchievement[];
  readonly achievementCount: number;
}

export type ProfilePuzzleKind = 'daily' | 'bonus';

export interface ProfileHistoryItem {
  readonly id: number;
  readonly puzzleId: number;

  readonly playedOn: string;
  readonly submittedAtUtc: string;

  readonly seconds: number;
  readonly wrongMoves: number;
  readonly usedHint: boolean;
  readonly hintCount: number;

  readonly isScoreDepleted: boolean;
  readonly isSolved: boolean;

  readonly score: number;
  readonly rating: number;
  readonly themes: string;

  readonly kind: ProfilePuzzleKind;
  readonly xp: number;
}

export interface ProfileHistoryResponse {
  readonly page: number;
  readonly pageSize: number;
  readonly total: number;
  readonly items: readonly ProfileHistoryItem[];
}

export interface ProfileWatchData {
  readonly id: number;
  readonly puzzleId: number;

  readonly fen: string;
  readonly moves: string;
  readonly rating: number;
  readonly themes: string;

  readonly playedOn: string;
  readonly submittedAtUtc: string;
}

function isRecord(
  value: unknown,
): value is Record<string, unknown> {
  return typeof value === 'object'
    && value !== null
    && !Array.isArray(value);
}

function isInteger(
  value: unknown,
  minimum = 0,
): value is number {
  return typeof value === 'number'
    && Number.isSafeInteger(value)
    && value >= minimum;
}

function isNumber(
  value: unknown,
  minimum = 0,
): value is number {
  return typeof value === 'number'
    && Number.isFinite(value)
    && value >= minimum;
}

function isText(value: unknown): value is string {
  return typeof value === 'string'
    && value.trim().length > 0;
}

function isDate(value: unknown): value is string {
  if (
    typeof value !== 'string'
    || !/^\d{4}-\d{2}-\d{2}$/.test(value)
    || value.startsWith('0000')
  ) {
    return false;
  }

  const date = new Date(`${value}T00:00:00Z`);

  return Number.isFinite(date.getTime())
    && date.toISOString().slice(0, 10) === value;
}

function isTimestamp(value: unknown): value is string {
  return typeof value === 'string'
    && /^\d{4}-\d{2}-\d{2}T/.test(value)
    && isDate(value.slice(0, 10))
    && Number.isFinite(Date.parse(value));
}

export function isProfileAchievement(
  value: unknown,
): value is ProfileAchievement {
  if (!isRecord(value)) {
    return false;
  }

  return isText(value['id'])
    && isText(value['title'])
    && isText(value['description'])
    && typeof value['unlocked'] === 'boolean'
    && isInteger(value['progress'])
    && isInteger(value['goal'], 1)
    && value['progress'] <= value['goal']
    && (
      value['unlocked']
        ? isTimestamp(value['unlockedAtUtc'])
          && value['progress'] === value['goal']
        : value['unlockedAtUtc'] === null
    );
}

export function isProfileSummary(
  value: unknown,
): value is ProfileSummary {
  if (!isRecord(value)) {
    return false;
  }

  const integerFields = [
    'xp',
    'currentStreak',
    'bestStreak',
    'solved',
    'dailySolved',
    'bonusSolved',
    'perfect',
    'noHint',
    'noWrong',
    'hardSolved',
    'averageSeconds',
    'achievementCount',
  ];

  if (!integerFields.every(key => isInteger(value[key]))) {
    return false;
  }

  const achievements = value['achievements'];
  const progress = value['levelProgress'];

  return isInteger(value['level'], 1)
    && isText(value['rank'])
    && isNumber(value['averageWrongMoves'])
    && isNumber(progress)
    && progress <= 1
    && Array.isArray(achievements)
    && achievements.every(isProfileAchievement)
    && achievements.length === value['achievementCount']
    && new Set(achievements.map(item => item.id)).size
      === achievements.length;
}

export function isProfileHistoryItem(
  value: unknown,
): value is ProfileHistoryItem {
  if (!isRecord(value)) {
    return false;
  }

  return isInteger(value['id'], 1)
    && isInteger(value['puzzleId'], 1)
    && isDate(value['playedOn'])
    && isTimestamp(value['submittedAtUtc'])
    && isInteger(value['seconds'])
    && isInteger(value['wrongMoves'])
    && typeof value['usedHint'] === 'boolean'
    && isInteger(value['hintCount'])
    && typeof value['isScoreDepleted'] === 'boolean'
    && typeof value['isSolved'] === 'boolean'
    && value['isSolved'] !== value['isScoreDepleted']
    && isNumber(value['score'])
    && isInteger(value['rating'])
    && typeof value['themes'] === 'string'
    && (
      value['kind'] === 'daily'
      || value['kind'] === 'bonus'
    )
    && isInteger(value['xp']);
}

export function isProfileHistoryResponse(
  value: unknown,
): value is ProfileHistoryResponse {
  if (!isRecord(value)) {
    return false;
  }

  const page = value['page'];
  const pageSize = value['pageSize'];
  const total = value['total'];
  const items = value['items'];

  return isInteger(page, 1)
    && page <= 10000
    && isInteger(pageSize, 1)
    && pageSize <= 50
    && isInteger(total)
    && Array.isArray(items)
    && items.length <= pageSize
    && items.length <= total
    && items.every(isProfileHistoryItem)
    && new Set(items.map(item => item.id)).size === items.length;
}

export function isProfileWatchData(
  value: unknown,
): value is ProfileWatchData {
  if (!isRecord(value)) {
    return false;
  }

  return isInteger(value['id'], 1)
    && isInteger(value['puzzleId'], 1)
    && isText(value['fen'])
    && isText(value['moves'])
    && isInteger(value['rating'])
    && typeof value['themes'] === 'string'
    && isDate(value['playedOn'])
    && isTimestamp(value['submittedAtUtc']);
}

export function isPerfectAttempt(
  item: ProfileHistoryItem,
): boolean {
  return item.isSolved
    && !item.isScoreDepleted
    && item.wrongMoves === 0
    && item.hintCount === 0
    && !item.usedHint;
}

export function getProfileThemes(
  themes: string,
): readonly string[] {
  return themes.trim().split(/\s+/).filter(Boolean);
}

export function getProfileMoves(
  moves: string,
): readonly string[] {
  return moves.trim().split(/\s+/).filter(Boolean);
}