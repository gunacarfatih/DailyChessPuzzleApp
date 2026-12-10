import {
  LeaderboardPeriod,
  isLeaderboardPeriod,
} from './leaderboard-response';

import {
  normalizeCountryCode,
} from '../constants/country-catalog';

export interface LeaderboardRequest {
  readonly country?: string | null;
  readonly limit?: number;
  readonly period?: LeaderboardPeriod;
  readonly startDate?: string;
  readonly endDate?: string;
}

export const DEFAULT_LEADERBOARD_LIMIT = 10;

export function normalizeLeaderboardCountry(
  country: string | null | undefined,
): string | null {
  return normalizeCountryCode(country);
}

export function isLeaderboardDate(
  value: unknown,
): value is string {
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

export function isLeaderboardLimit(
  value: unknown,
): value is number {
  return typeof value === 'number' &&
    Number.isInteger(value) &&
    value >= 1 &&
    value <= 100;
}

export function isValidLeaderboardRequest(
  request: LeaderboardRequest,
): boolean {
  if (
    request.limit !== undefined &&
    !isLeaderboardLimit(request.limit)
  ) {
    return false;
  }

  if (
    request.country?.trim() &&
    !normalizeLeaderboardCountry(request.country)
  ) {
    return false;
  }

  if (
    request.period !== undefined &&
    !isLeaderboardPeriod(request.period)
  ) {
    return false;
  }

  const start = request.startDate;
  const end = request.endDate;

  if (start !== undefined && !isLeaderboardDate(start)) {
    return false;
  }

  if (end !== undefined && !isLeaderboardDate(end)) {
    return false;
  }

  return start === undefined ||
    end === undefined ||
    start <= end;
}