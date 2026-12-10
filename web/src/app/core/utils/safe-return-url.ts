const allowedRoutes = new Set<string>([
  '/',
  '/profile',
  '/settings',
  '/leaderboard',
  '/puzzle/daily',
  '/puzzle/bonus',
]);

export function safeReturnUrl(
  value: string | null | undefined,
): string {
  if (typeof value !== 'string') {
    return '/';
  }

  return allowedRoutes.has(value)
    ? value
    : '/';
}