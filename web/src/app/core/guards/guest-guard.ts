import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { AuthSessionStore } from '../services/auth-session-store';

export const guestGuard: CanActivateFn = () => {
  const store = inject(AuthSessionStore);
  const router = inject(Router);

  return store.isAuthenticated()
    ? router.createUrlTree(['/'])
    : true;
};