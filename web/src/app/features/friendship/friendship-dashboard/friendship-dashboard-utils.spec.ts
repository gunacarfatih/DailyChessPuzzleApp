import { getUserInitials } from './friendship-dashboard-utils';

describe('getUserInitials', () => {
  it('returns the first two uppercase characters', () => {
    expect(getUserInitials('player')).toBe('PL');
  });

  it('trims leading whitespace', () => {
    expect(getUserInitials('  player')).toBe('PL');
  });

  it('trims trailing whitespace', () => {
    expect(getUserInitials('player  ')).toBe('PL');
  });

  it('supports single-character usernames', () => {
    expect(getUserInitials('a')).toBe('A');
  });

  it('handles empty usernames', () => {
    expect(getUserInitials('')).toBe('');
  });

  it('handles whitespace-only usernames', () => {
    expect(getUserInitials('   ')).toBe('');
  });

  it('preserves numeric characters', () => {
    expect(getUserInitials('12player')).toBe('12');
  });

  it('supports accented characters', () => {
    expect(getUserInitials('élise')).toBe('ÉL');
  });
});
