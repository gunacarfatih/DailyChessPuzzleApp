import {
  inject,
  Pipe,
  PipeTransform,
} from '@angular/core';

import { TranslocoService } from '@jsverse/transloco';

import { Language } from './language';
import { LOCALIZED_TEXT_MAP } from './localized-text-map';

@Pipe({
  name: 'localizedText',
  standalone: true,
  pure: false,
})
export class LocalizedText implements PipeTransform {
  private readonly transloco = inject(TranslocoService);
  private readonly language = inject(Language);

  transform(value: string | null | undefined): string {
    const language = this.language.active();

    if (!value) {
      return '';
    }

    const normalized = value.trim().replace(/\s+/g, ' ');

    if (!Object.hasOwn(LOCALIZED_TEXT_MAP, normalized)) {
      return value;
    }

    const key = LOCALIZED_TEXT_MAP[normalized];

    return this.transloco.translate(key, {}, language);
  }
}