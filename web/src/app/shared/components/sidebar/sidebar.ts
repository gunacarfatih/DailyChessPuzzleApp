import { TranslocoPipe } from '@jsverse/transloco';
import {
  Component,
  DestroyRef,
  inject,
  signal,
} from '@angular/core';

import {
  Router,
  RouterLink,
  RouterLinkActive,
} from '@angular/router';

import {
  takeUntilDestroyed,
} from '@angular/core/rxjs-interop';

import { finalize } from 'rxjs';

import {
  AuthSessionStore,
} from '../../../core/services/auth-session-store';

import {
  SessionLogout,
} from '../../../core/services/session-logout';

@Component({
  selector: 'app-sidebar',
  imports: [RouterLink, RouterLinkActive, TranslocoPipe],
  templateUrl: './sidebar.html',
  styleUrl: './sidebar.scss',
})
export class Sidebar {
  protected readonly session = inject(AuthSessionStore);

  private readonly router = inject(Router);
  private readonly destroyRef = inject(DestroyRef);

  protected readonly loggingOut = signal(false);
  protected readonly logoutWarning = signal<string | null>(null);

  protected readonly navigation = [
    { label: 'home', path: '/', icon: '⌂' },
    { label: 'dailyPuzzle', path: '/puzzle/daily', icon: '♟' },
    { label: 'webBonusPuzzle', path: '/puzzle/bonus', icon: '♛' },
    { label: 'leaderboard', path: '/leaderboard', icon: '☆' },
    { label: 'profile', path: '/profile', icon: '♙' },
    { label: 'settings', path: '/settings', icon: '⚙' },
  ];

  private readonly logoutService = inject(SessionLogout);

  protected logout(): void {
    if (this.loggingOut() || !this.session.isAuthenticated()) {
      return;
    }

    this.loggingOut.set(true);
    this.logoutWarning.set(null);

    this.logoutService.logout().pipe(
      takeUntilDestroyed(this.destroyRef),

      finalize(() => {
        this.loggingOut.set(false);
      }),
    ).subscribe({
      next: () => {
        if (!this.session.isAuthenticated()) {
          void this.router.navigateByUrl('/');
        }
      },

      error: () => {
        if (!this.session.isAuthenticated()) {
          this.logoutWarning.set(
            'webLogoutWarning',
          );

          void this.router.navigateByUrl('/');
        }
      },
    });
  }
}