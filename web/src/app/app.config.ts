import { TokenRefresh } from './core/services/token-refresh';
import {
  ApplicationConfig,
  inject,
  isDevMode,
  provideAppInitializer,
  provideBrowserGlobalErrorListeners,
} from '@angular/core';

import { provideRouter } from '@angular/router';

import {
  provideHttpClient,
  withInterceptors,
} from '@angular/common/http';

import {
  provideTransloco,
} from '@jsverse/transloco';

import { routes } from './app.routes';

import {
  errorInterceptor,
} from './core/interceptors/error-interceptor';

import {
  authInterceptor,
} from './core/interceptors/auth-interceptor';

import {
  DEFAULT_LANGUAGE,
  SUPPORTED_LANGUAGES,
} from './core/i18n/language-config';

import {
  TranslocoHttpLoader,
} from './core/i18n/transloco-loader';

import {
  Language,
} from './core/i18n/language';

export const appConfig: ApplicationConfig = {
  providers: [
    provideBrowserGlobalErrorListeners(),

    provideRouter(routes),

    provideAppInitializer(() =>
      inject(TokenRefresh).restoreSession(),
    ),

    provideHttpClient(
      withInterceptors([
        errorInterceptor,
        authInterceptor,
      ]),
    ),

    provideTransloco({
      config: {
        availableLangs: SUPPORTED_LANGUAGES.map(
          language => language.id,
        ),
        defaultLang: DEFAULT_LANGUAGE,
        fallbackLang: DEFAULT_LANGUAGE,
        reRenderOnLangChange: true,
        prodMode: !isDevMode(),
        missingHandler: {
          useFallbackTranslation: true,
        },
      },
      loader: TranslocoHttpLoader,
    }),

    provideAppInitializer(() =>
      inject(Language).initialize(),
    ),
  ],
};
