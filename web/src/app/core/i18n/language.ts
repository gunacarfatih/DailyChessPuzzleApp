import {
  Injectable,
  computed,
  inject,
  signal,
} from '@angular/core';

import { DOCUMENT } from '@angular/common';

import {
  TranslocoService,
} from '@jsverse/transloco';

import { firstValueFrom } from 'rxjs';

import {
  AppLanguage,
  DEFAULT_LANGUAGE,
  LANGUAGE_STORAGE_KEY,
  SUPPORTED_LANGUAGES,
  detectLanguage,
  getLanguageLocale,
  isAppLanguage,
} from './language-config';

@Injectable({ providedIn: 'root' })
export class Language {
  private readonly transloco = inject(TranslocoService);
  private readonly document = inject(DOCUMENT);

  private readonly currentLanguage =
    signal<AppLanguage>(DEFAULT_LANGUAGE);

  private readonly changingLanguage = signal(false);

  private requestGeneration = 0;

  readonly active = this.currentLanguage.asReadonly();

  readonly changing = this.changingLanguage.asReadonly();

  readonly available = SUPPORTED_LANGUAGES;

  readonly locale = computed(() =>
    getLanguageLocale(this.active()),
  );

  async initialize(): Promise<void> {
    const preferred = this.readPreference()
      ?? this.browserLanguage();

    if (await this.activate(preferred, false)) {
      return;
    }

    if (preferred !== DEFAULT_LANGUAGE) {
      await this.activate(DEFAULT_LANGUAGE, false);
    }
  }

  async setLanguage(language: AppLanguage): Promise<boolean> {
    if (!isAppLanguage(language)) {
      return false;
    }

    return this.activate(language, true);
  }

  async useSystemLanguage(): Promise<boolean> {
    const success = await this.activate(
      this.browserLanguage(),
      false,
    );

    if (success) {
      try {
        this.document.defaultView?.localStorage.removeItem(
          LANGUAGE_STORAGE_KEY,
        );
      } catch {
        // Storage may be unavailable.
      }
    }

    return success;
  }

  private async activate(
    language: AppLanguage,
    persist: boolean,
  ): Promise<boolean> {
    const generation = ++this.requestGeneration;

    this.changingLanguage.set(true);

    try {
      await firstValueFrom(
        this.transloco.load(language),
      );

      if (generation !== this.requestGeneration) {
        return false;
      }

      this.transloco.setActiveLang(language);
      this.currentLanguage.set(language);

      this.document.documentElement.lang = language;

      if (persist) {
        this.writePreference(language);
      }

      return true;
    } catch {
      return false;
    } finally {
      if (generation === this.requestGeneration) {
        this.changingLanguage.set(false);
      }
    }
  }

  private readPreference(): AppLanguage | null {
    try {
      const stored =
        this.document.defaultView?.localStorage.getItem(
          LANGUAGE_STORAGE_KEY,
        );

      return isAppLanguage(stored)
        ? stored
        : null;
    } catch {
      return null;
    }
  }

  private writePreference(language: AppLanguage): void {
    try {
      this.document.defaultView?.localStorage.setItem(
        LANGUAGE_STORAGE_KEY,
        language,
      );
    } catch {
      // Language switching still works without storage.
    }
  }

  private browserLanguage(): AppLanguage {
    const navigator = this.document.defaultView?.navigator;

    return detectLanguage(
      navigator?.languages?.length
        ? navigator.languages
        : navigator?.language
          ? [navigator.language]
          : [],
    );
  }
}