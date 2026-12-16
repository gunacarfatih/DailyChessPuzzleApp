const allowedRoutes = new Set<string>([
  '/',
  '/profile',
  '/settings',
  '/leaderboard',
  '/puzzle/daily',
  '/puzzle/bonus',
  '/more',
  '/messages',
  '/friends',
  '/battle',
  '/practice',
  '/rush',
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