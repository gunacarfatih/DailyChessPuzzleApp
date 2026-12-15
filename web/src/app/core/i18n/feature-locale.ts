import { registerLocaleData } from '@angular/common';
import localeTr from '@angular/common/locales/tr';
import localeEn from '@angular/common/locales/en';
import localeDe from '@angular/common/locales/de';
import localeFr from '@angular/common/locales/fr';
import localeEs from '@angular/common/locales/es';

registerLocaleData(localeTr);
registerLocaleData(localeEn);
registerLocaleData(localeDe);
registerLocaleData(localeFr);
registerLocaleData(localeEs);

export function featureLocale(language: string): string {
  const normalized = language.toLowerCase().split(/[-_]/)[0];

  switch (normalized) {
    case 'tr':
    case 'en':
    case 'de':
    case 'fr':
    case 'es':
      return normalized;

    default:
      return 'en';
  }
}
