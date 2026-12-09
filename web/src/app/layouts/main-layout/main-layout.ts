import {
  Component,
  effect,
  inject,
} from '@angular/core';

import {
  Router,
  RouterOutlet,
} from '@angular/router';

import {
  Sidebar,
} from '../../shared/components/sidebar/sidebar';

import {
  Header,
} from '../../shared/components/header/header';

import {
  AuthSessionStore,
} from '../../core/services/auth-session-store';

const protectedRoutes = new Set([
  '/profile',
  '/puzzle/bonus',
]);

@Component({
  selector: 'app-main-layout',
  imports: [RouterOutlet, Sidebar, Header],
  templateUrl: './main-layout.html',
  styleUrl: './main-layout.scss',
})
export class MainLayout {
  private readonly session = inject(AuthSessionStore);
  private readonly router = inject(Router);

  constructor() {
    effect(() => {
      if (this.session.isAuthenticated()) {
        return;
      }

      const currentPath = this.router.url.split(/[?#]/)[0];

      if (protectedRoutes.has(currentPath)) {
        void this.router.navigate(['/login'], {
          queryParams: {
            returnUrl: currentPath,
          },
          replaceUrl: true,
        });
      }
    });
  }
}