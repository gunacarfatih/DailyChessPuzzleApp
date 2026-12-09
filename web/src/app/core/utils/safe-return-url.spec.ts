import { safeReturnUrl } from './safe-return-url';

describe('Safe return URL', () => {
  it.each([
    '/',
    '/profile',
    '/settings',
    '/leaderboard',
    '/puzzle/daily',
    '/puzzle/bonus',
  ])('should allow internal route %s', route => {
    expect(safeReturnUrl(route)).toBe(route);
  });

  it.each([
    null,
    undefined,
    '',
    'https://example.com',
    'http://example.com',
    '//example.com',
    '/\example.com',
    'javascript:alert(1)',
    '/login',
    '/register',
    '/unknown',
    '/%2Fexample.com',
    '/profile/../login',
    '/profile?redirect=https://example.com',
    ' /profile',
    '/profile#fragment',
  ])('should reject unsafe route %s', route => {
    expect(safeReturnUrl(route)).toBe('/');
  });
});