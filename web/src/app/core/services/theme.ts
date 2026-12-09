import { DOCUMENT } from '@angular/common';
import { inject, Injectable, signal } from '@angular/core';

export type ThemeMode = 'dark' | 'light';

@Injectable({
  providedIn: 'root',
})
export class Theme {
  private readonly document = inject(DOCUMENT);
  private readonly storageKey = 'checkrix-theme';

  private readonly currentMode = signal<ThemeMode>(
    this.readStoredTheme()
  );

  readonly mode = this.currentMode.asReadonly();

  constructor() {
    this.applyTheme(this.currentMode());
  }

  setTheme(mode: ThemeMode): void {
    this.currentMode.set(mode);
    this.applyTheme(mode);

    try {
      this.document.defaultView?.localStorage.setItem(
        this.storageKey,
        mode
      );
    } catch {
      // Depolama engellense bile tema çalışmaya devam eder.
    }
  }

  toggle(): void {
    this.setTheme(
      this.currentMode() === 'dark' ? 'light' : 'dark'
    );
  }

  private applyTheme(mode: ThemeMode): void {
    this.document.documentElement.setAttribute(
      'data-theme',
      mode
    );
  }

  private readStoredTheme(): ThemeMode {
    try {
      const stored =
        this.document.defaultView?.localStorage.getItem(
          this.storageKey
        );

      return stored === 'light' ? 'light' : 'dark';
    } catch {
      return 'dark';
    }
  }
}