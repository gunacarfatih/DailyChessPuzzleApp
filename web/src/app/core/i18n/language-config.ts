export const SUPPORTED_LANGUAGES = [
  { id: 'tr', label: 'Türkçe', locale: 'tr-TR' },
  { id: 'en', label: 'English', locale: 'en-US' },
  { id: 'de', label: 'Deutsch', locale: 'de-DE' },
  { id: 'fr', label: 'Français', locale: 'fr-FR' },
  { id: 'es', label: 'Español', locale: 'es-ES' },
] as const;

export type AppLanguage =
  typeof SUPPORTED_LANGUAGES[number]['id'];

export const DEFAULT_LANGUAGE: AppLanguage = 'en';

export const LANGUAGE_STORAGE_KEY = 'checkrix-language';

export function isAppLanguage(
  value: unknown,
): value is AppLanguage {
  return SUPPORTED_LANGUAGES.some(
    language => language.id === value,
  );
}

export function normalizeLanguage(
  value: unknown,
): AppLanguage | null {
  if (typeof value !== 'string') {
    return null;
  }

  const normalized = value
    .trim()
    .toLowerCase()
    .split(/[-_]/)[0];

  return isAppLanguage(normalized)
    ? normalized
    : null;
}

export function detectLanguage(
  preferredLanguages: readonly string[],
): AppLanguage {
  for (const language of preferredLanguages) {
    const normalized = normalizeLanguage(language);

    if (normalized !== null) {
      return normalized;
    }
  }

  return DEFAULT_LANGUAGE;
}

export function getLanguageLocale(
  language: AppLanguage,
): string {
  return SUPPORTED_LANGUAGES.find(
    item => item.id === language,
  )?.locale ?? 'en-US';
}