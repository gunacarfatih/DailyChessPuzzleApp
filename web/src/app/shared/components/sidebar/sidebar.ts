import {
  computed as navigationComputed,
  effect as navigationEffect,
  untracked as navigationUntracked,
  inject as navigationInject,
} from '@angular/core';

import {
  Router as NavigationRouter,
  NavigationEnd,
} from '@angular/router';

import { toSignal } from '@angular/core/rxjs-interop';
import { filter, map, startWith } from 'rxjs';

import { FriendshipStore } from '../../../core/services/friendship-store';
import { MessagingStore } from '../../../core/services/messaging-store';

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
  // W10_NAVIGATION_START

  private readonly navigationRouter = navigationInject(NavigationRouter);
  private readonly navigationFriends = navigationInject(FriendshipStore);
  private readonly navigationMessages = navigationInject(MessagingStore);

  readonly mainNavigation = [
    {
      path: '/',
      label: 'Ana Sayfa',
      icon: '⌂',
    },
    {
      path: '/puzzle',
      label: 'Bulmaca',
      icon: '♞',
    },
    {
      path: '/leaderboard',
      label: 'Liderlik Tablosu',
      icon: '☆',
    },
    {
      path: '/more',
      label: 'Diğer',
      icon: '☰',
    },
  ] as const;

  private readonly navigationUrl = toSignal(
    this.navigationRouter.events.pipe(
      filter(event => event instanceof NavigationEnd),
      map(() => this.navigationRouter.url),
      startWith(this.navigationRouter.url),
    ),
    { requireSync: true },
  );

  readonly activeNavigation = navigationComputed(() => {
    const path = this.navigationUrl().split(/[?#]/)[0];

    if (path === '/') {
      return '/';
    }

    if (
      path === '/puzzle'
      || path.startsWith('/puzzle/')
      || path === '/rush'
      || path.startsWith('/rush/')
      || path === '/practice'
      || path.startsWith('/practice/')
      || path === '/battle'
      || path.startsWith('/battle/')
    ) {
      return '/puzzle';
    }

    if (
      path === '/leaderboard'
      || path.startsWith('/leaderboard/')
    ) {
      return '/leaderboard';
    }

    if (
      path === '/more'
      || path === '/profile'
      || path.startsWith('/profile/')
      || path === '/friends'
      || path.startsWith('/friends/')
      || path === '/messages'
      || path.startsWith('/messages/')
      || path === '/settings'
      || path.startsWith('/settings/')
    ) {
      return '/more';
    }

    return null;
  });

  // W10_NAVIGATION_END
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

  readonly navigationUnreadMessages = navigationComputed(() =>
    this.session.isAuthenticated()
      ? this.navigationMessages.unreadCount()
      : 0,
  );

  readonly navigationMessageRequests = navigationComputed(() =>
    this.session.isAuthenticated()
      ? this.navigationMessages.pendingRequestCount()
      : 0,
  );

  readonly navigationFriendRequests = navigationComputed(() =>
    this.session.isAuthenticated()
      ? this.navigationFriends.incomingItems().length
      : 0,
  );

  readonly navigationNotificationCount = navigationComputed(() =>
    this.navigationUnreadMessages()
    + this.navigationMessageRequests()
    + this.navigationFriendRequests(),
  );

  readonly navigationNotificationLabel = navigationComputed(() => {
    const count = this.navigationNotificationCount();
    return count > 99 ? '99+' : String(count);
  });

  private readonly navigationNotificationEffect = navigationEffect(() => {
    const authenticated = this.session.isAuthenticated();
    this.session.generation();

    navigationUntracked(() => {
      if (!authenticated) {
        return;
      }

      void this.navigationMessages.loadUnread();
      void this.navigationFriends.loadIncomingRequests();
    });
  });
}
