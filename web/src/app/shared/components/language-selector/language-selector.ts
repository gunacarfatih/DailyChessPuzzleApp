import {
  Component,
  inject,
  signal,
} from '@angular/core';

import { TranslocoPipe } from '@jsverse/transloco';

import { Language } from '../../../core/i18n/language';

import {
  isAppLanguage,
} from '../../../core/i18n/language-config';

@Component({
  selector: 'app-language-selector',
  imports: [TranslocoPipe],
  templateUrl: './language-selector.html',
  styleUrl: './language-selector.scss',
})
export class LanguageSelector {
  readonly language = inject(Language);

  readonly failed = signal(false);

  async change(event: Event): Promise<void> {
    const select = event.target as HTMLSelectElement;
    const value = select.value;

    if (!isAppLanguage(value)) {
      select.value = this.language.active();
      return;
    }

    this.failed.set(false);

    const success =
      await this.language.setLanguage(value);

    if (!success) {
      select.value = this.language.active();
      this.failed.set(true);
    }
  }
}