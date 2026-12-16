import { TestBed } from '@angular/core/testing';
import { TranslocoService } from '@jsverse/transloco';
import { Subject } from 'rxjs';

import { featureLocale } from './feature-locale';
import { injectFeatureLocale } from './feature-locale-signal';

describe('injectFeatureLocale', () => {
  let changes: Subject<string>;
  let activeLanguage: string;

  beforeEach(() => {
    activeLanguage = 'tr';
    changes = new Subject<string>();

    TestBed.configureTestingModule({
      providers: [
        {
          provide: TranslocoService,
          useValue: {
            langChanges$: changes.asObservable(),
            getActiveLang: () => activeLanguage,
          },
        },
      ],
    });
  });

  function createLocale() {
    return TestBed.runInInjectionContext(
      () => injectFeatureLocale(),
    );
  }

  it('uses the initial active language', () => {
    const locale = createLocale();

    expect(locale()).toBe(featureLocale('tr'));
  });

  it('supports a different initial language', () => {
    activeLanguage = 'en';

    const locale = createLocale();

    expect(locale()).toBe(featureLocale('en'));
  });

  it('reacts to language changes', () => {
    const locale = createLocale();

    changes.next('de');

    expect(locale()).toBe(featureLocale('de'));
  });

  it('reacts to consecutive supported language changes', () => {
    const locale = createLocale();

    for (const language of ['en', 'de', 'fr', 'es', 'tr']) {
      changes.next(language);

      expect(locale()).toBe(featureLocale(language));
    }
  });

  it('uses the shared fallback for unsupported languages', () => {
    const locale = createLocale();

    changes.next('unsupported');

    expect(locale()).toBe(featureLocale('unsupported'));
  });

  it('keeps multiple consumers synchronized', () => {
    const first = createLocale();
    const second = createLocale();

    changes.next('fr');

    expect(first()).toBe(featureLocale('fr'));
    expect(second()).toBe(featureLocale('fr'));
  });
});
