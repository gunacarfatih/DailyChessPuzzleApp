export const LEADERBOARD_PERIODS = [
  'daily',
  'weekly',
  'monthly',
  'alltime',
] as const;

export type LeaderboardPeriod =
  typeof LEADERBOARD_PERIODS[number];

export interface LeaderboardEntry {
  readonly rank: number;
  readonly publicId: string;
  readonly username: string;
  readonly totalScore: number;
  readonly solvedCount: number;
}

export interface LeaderboardPeriodResponse {
  readonly period: string;
  readonly startDate: string | null;
  readonly endDate: string | null;
  readonly rankings: readonly LeaderboardEntry[];
  readonly currentUser: LeaderboardEntry | null;
}

export interface LeaderboardResponse {
  readonly daily: LeaderboardPeriodResponse;
  readonly weekly: LeaderboardPeriodResponse;
  readonly monthly: LeaderboardPeriodResponse;
  readonly allTime: LeaderboardPeriodResponse;
  readonly customRange: LeaderboardPeriodResponse | null;
}

function isRecord(
  value: unknown,
): value is Record<string, unknown> {
  return typeof value === 'object' &&
    value !== null &&
    !Array.isArray(value);
}

function isInteger(
  value: unknown,
  minimum: number,
): value is number {
  return typeof value === 'number' &&
    Number.isSafeInteger(value) &&
    value >= minimum;
}

function isDate(value: unknown): boolean {
  if (value === null) {
    return true;
  }

  if (
    typeof value !== 'string' ||
    !/^\d{4}-\d{2}-\d{2}$/.test(value)
  ) {
    return false;
  }

  const date = new Date(`${value}T00:00:00Z`);

  return Number.isFinite(date.getTime()) &&
    date.toISOString().slice(0, 10) === value;
}

export function isLeaderboardPeriod(
  value: unknown,
): value is LeaderboardPeriod {
  return LEADERBOARD_PERIODS.some(
    period => period === value,
  );
}

export function isLeaderboardEntry(
  value: unknown,
): value is LeaderboardEntry {
  if (!isRecord(value)) {
    return false;
  }

  return isInteger(value['rank'], 1) &&
    typeof value['publicId'] === 'string' &&
    value['publicId'].length > 0 &&
    typeof value['username'] === 'string' &&
    typeof value['totalScore'] === 'number' &&
    Number.isFinite(value['totalScore']) &&
    value['totalScore'] >= 0 &&
    isInteger(value['solvedCount'], 0);
}

export function isLeaderboardPeriodResponse(
  value: unknown,
): value is LeaderboardPeriodResponse {
  if (!isRecord(value)) {
    return false;
  }

  return typeof value['period'] === 'string' &&
    isDate(value['startDate']) &&
    isDate(value['endDate']) &&
    Array.isArray(value['rankings']) &&
    value['rankings'].every(isLeaderboardEntry) &&
    (
      value['currentUser'] === null ||
      isLeaderboardEntry(value['currentUser'])
    );
}

export function isLeaderboardResponse(
  value: unknown,
): value is LeaderboardResponse {
  if (!isRecord(value)) {
    return false;
  }

  return isLeaderboardPeriodResponse(value['daily']) &&
    isLeaderboardPeriodResponse(value['weekly']) &&
    isLeaderboardPeriodResponse(value['monthly']) &&
    isLeaderboardPeriodResponse(value['allTime']) &&
    (
      value['customRange'] === null ||
      isLeaderboardPeriodResponse(value['customRange'])
    );
}

export function selectLeaderboardPeriod(
  response: LeaderboardResponse,
  period: LeaderboardPeriod,
): LeaderboardPeriodResponse {
  return period === 'alltime'
    ? response.allTime
    : response[period];
}