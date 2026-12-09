import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';

import {
  Translation,
  TranslocoLoader,
} from '@jsverse/transloco';

import {
  DEFAULT_LANGUAGE,
  isAppLanguage,
} from './language-config';

@Injectable({ providedIn: 'root' })
export class TranslocoHttpLoader implements TranslocoLoader {
  private readonly http = inject(HttpClient);

  getTranslation(language: string) {
    const safeLanguage = isAppLanguage(language)
      ? language
      : DEFAULT_LANGUAGE;

    return this.http.get<Translation>(
      `i18n/${safeLanguage}.json`,
    );
  }
}