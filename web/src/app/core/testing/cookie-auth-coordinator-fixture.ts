import { defer, Observable } from 'rxjs';
import { CookieAuthCoordinator } from '../services/cookie-auth-coordinator';

export const cookieAuthCoordinatorTestProvider = {
  provide: CookieAuthCoordinator,
  useValue: {
    run<T>(operation: () => Observable<T>): Observable<T> {
      return defer(operation);
    },
  },
};
