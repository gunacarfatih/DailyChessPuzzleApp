export const SignalREndpoints = {
  leaderboard: '/hubs/leaderboard',
  social: '/hubs/social',
  battle: '/hubs/battle',
} as const;

export type SignalRHub =
  keyof typeof SignalREndpoints;
