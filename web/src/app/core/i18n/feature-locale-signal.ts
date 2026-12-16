import { inject } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { TranslocoService } from '@jsverse/transloco';

import { featureLocale } from './feature-locale';

export function injectFeatureLocale(): () => string {
  const transloco = inject(TranslocoService);

  const language = toSignal(transloco.langChanges$, {
    initialValue: transloco.getActiveLang(),
  });

  return () => featureLocale(language());
}
