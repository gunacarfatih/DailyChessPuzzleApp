import { Injectable } from '@angular/core';

import {
  LeaderboardPeriod,
  isLeaderboardPeriod,
} from '../models/leaderboard-response';

import {
  normalizeCountryCode,
} from '../constants/country-catalog';

export interface LeaderboardPreference {
  readonly period: LeaderboardPeriod;
  readonly country: string | null;
}

const STORAGE_KEY = 'checkrix-leaderboard-preferences';

function defaultPreference(): LeaderboardPreference {
  return {
    period: 'daily',
    country: null,
  };
}

@Injectable({ providedIn: 'root' })
export class LeaderboardPreferences {
  load(): LeaderboardPreference {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);

      if (!raw) {
        return defaultPreference();
      }

      const data: unknown = JSON.parse(raw);

      if (
        typeof data !== 'object' ||
        data === null ||
        Array.isArray(data)
      ) {
        return defaultPreference();
      }

      const value = data as Record<string, unknown>;

      return {
        period: isLeaderboardPeriod(value['period'])
          ? value['period']
          : 'daily',

        country: typeof value['country'] === 'string'
          ? normalizeCountryCode(value['country'])
          : null,
      };
    } catch {
      return defaultPreference();
    }
  }

  save(preference: LeaderboardPreference): void {
    try {
      localStorage.setItem(
        STORAGE_KEY,
        JSON.stringify({
          period: isLeaderboardPeriod(preference.period)
            ? preference.period
            : 'daily',

          country: normalizeCountryCode(
            preference.country,
          ),
        }),
      );
    } catch {
      // Storage errors must not block leaderboard access.
    }
  }

  clear(): void {
    try {
      localStorage.removeItem(STORAGE_KEY);
    } catch {
      // Storage may be unavailable.
    }
  }
}