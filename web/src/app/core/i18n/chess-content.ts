import {
  inject,
  Pipe,
  PipeTransform,
} from '@angular/core';

import { TranslocoService } from '@jsverse/transloco';
import { Language } from './language';

export type ChessContentKind =
  | 'achievementTitle'
  | 'achievementDescription'
  | 'theme';

export function chessContentKey(
  value: string,
  kind: ChessContentKind,
): string {
  const normalized = value.trim();

  if (!/^[a-zA-Z0-9_]+$/.test(normalized)) {
    return '';
  }

  const suffix = normalized
    .split('_')
    .filter(Boolean)
    .map(part => part.charAt(0).toUpperCase() + part.slice(1))
    .join('');

  if (kind === 'theme') {
    const mate = /^mateIn([1-5])$/i.exec(normalized);

    if (mate) {
      return `themeMateIn${mate[1]}`;
    }

    return `theme${suffix}`;
  }

  const ending = kind === 'achievementTitle'
    ? 'Title'
    : 'Description';

  return `achievement${suffix}${ending}`;
}

@Pipe({
  name: 'chessContent',
  standalone: true,
  pure: false,
})
export class ChessContent implements PipeTransform {
  private readonly transloco = inject(TranslocoService);
  private readonly language = inject(Language);

  transform(
    value: string | null | undefined,
    kind: ChessContentKind,
    fallback?: string,
  ): string {
    const language = this.language.active();

    if (!value) {
      return fallback ?? '';
    }

    const key = chessContentKey(value, kind);

    if (!key) {
      return fallback ?? value;
    }

    const dictionary = this.transloco.getTranslation(language);

    if (!Object.hasOwn(dictionary, key)) {
      return fallback ?? value;
    }

    return this.transloco.translate(key, {}, language);
  }
}