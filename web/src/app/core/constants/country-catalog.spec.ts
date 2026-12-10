import {
  getCountryOptions,
  getCountryName,
  isCountryCode,
  normalizeCountryCode,
} from './country-catalog';

describe('Country catalog', () => {
  it('contains 249 ISO country and territory codes', () => {
    expect(getCountryOptions()).toHaveLength(249);
  });

  it('does not contain duplicate codes', () => {
    const codes = getCountryOptions().map(x => x.code);

    expect(new Set(codes).size).toBe(codes.length);
  });

  it('accepts Turkey', () => {
    expect(isCountryCode('TR')).toBe(true);
  });

  it('accepts Germany', () => {
    expect(isCountryCode('DE')).toBe(true);
  });

  it('accepts the United States', () => {
    expect(isCountryCode('US')).toBe(true);
  });

  it('rejects unknown codes', () => {
    expect(isCountryCode('ZZ')).toBe(false);
  });

  it('rejects null', () => {
    expect(isCountryCode(null)).toBe(false);
  });

  it('normalizes lowercase codes', () => {
    expect(normalizeCountryCode('tr')).toBe('TR');
  });

  it('removes surrounding whitespace', () => {
    expect(normalizeCountryCode(' DE ')).toBe('DE');
  });

  it('rejects invalid country codes', () => {
    expect(normalizeCountryCode('ZZ')).toBeNull();
  });

  it('rejects empty country codes', () => {
    expect(normalizeCountryCode('')).toBeNull();
  });

  it('rejects undefined country codes', () => {
    expect(normalizeCountryCode(undefined)).toBeNull();
  });

  it('rejects numeric country codes', () => {
    expect(normalizeCountryCode('12')).toBeNull();
  });

  it('returns Turkish country names', () => {
    expect(getCountryName('TR', 'tr-TR')).toBe('Türkiye');
  });

  it('returns English country names', () => {
    expect(getCountryName('DE', 'en')).toBe('Germany');
  });

  it('returns an empty name for invalid codes', () => {
    expect(getCountryName('ZZ')).toBe('');
  });

  it('sorts countries by localized name', () => {
    const options = getCountryOptions('tr-TR');

    for (let i = 1; i < options.length; i++) {
      expect(
        options[i - 1].name.localeCompare(
          options[i].name,
          'tr-TR',
        ),
      ).toBeLessThanOrEqual(0);
    }
  });
});