import { TranslocoTestingModule } from '@jsverse/transloco';

import tr from '../../../../public/i18n/tr.json';
import en from '../../../../public/i18n/en.json';
import de from '../../../../public/i18n/de.json';
import fr from '../../../../public/i18n/fr.json';
import es from '../../../../public/i18n/es.json';

export function getTranslocoTestingModule() {
  return TranslocoTestingModule.forRoot({
    langs: { tr, en, de, fr, es },
    translocoConfig: {
      availableLangs: ['tr', 'en', 'de', 'fr', 'es'],
      defaultLang: 'tr',
      fallbackLang: 'tr',
      reRenderOnLangChange: true,
    },
    preloadLangs: true,
  });
}