import { Routes } from '@angular/router';

import { MainLayout } from './layouts/main-layout/main-layout';

import { authGuard } from './core/guards/auth-guard';
import { guestGuard } from './core/guards/guest-guard';

export const routes: Routes = [
  {
    path: '',
    component: MainLayout,
    children: [
      {
        path: '',
        pathMatch: 'full',
        loadComponent: () =>
          import('./features/home/home')
            .then(m => m.Home),
      },
      {
        path: 'puzzle',
        pathMatch: 'full',
        loadComponent: () =>
          import('./features/puzzle/puzzle-hub/puzzle-hub')
            .then(m => m.PuzzleHub),
      },
      {
        path: 'more',
        loadComponent: () =>
          import('./features/more/more')
            .then(m => m.More),
      },
      {
        path: 'puzzle/daily',
        loadComponent: () =>
          import('./features/puzzle/daily/daily')
            .then(m => m.Daily),
      },
      {
        path: 'puzzle/bonus',
        canActivate: [authGuard],
        loadComponent: () =>
          import('./features/puzzle/bonus/bonus')
            .then(m => m.Bonus),
      },
      {
        path: 'rush',
        canDeactivate: [
          (page: import('./features/rush/rush-dashboard/rush-dashboard').RushDashboard) =>
            page.canLeave(),
        ],
        loadComponent: () =>
          import('./features/rush/rush-dashboard/rush-dashboard')
            .then(m => m.RushDashboard),
      },
      {
        path: 'battle',
        canActivate: [authGuard],
        loadComponent: () =>
          import('./features/battle/battle-dashboard/battle-dashboard')
            .then(m => m.BattleDashboard),
      },
      {
        path: 'practice',
        loadComponent: () =>
          import('./features/practice/practice-dashboard/practice-dashboard')
            .then(m => m.PracticeDashboard),
      },
      {
        path: 'friends',
        canActivate: [authGuard],
        loadComponent: () =>
          import('./features/friendship/friendship-dashboard/friendship-dashboard')
            .then(m => m.FriendshipDashboard),
      },
      {
        path: 'messages',
        canActivate: [authGuard],
        loadComponent: () =>
          import('./features/messaging/messaging-dashboard')
            .then(m => m.MessagingDashboard),
      },
      {
        path: 'leaderboard',
        loadComponent: () =>
          import('./features/leaderboard/leaderboard')
            .then(m => m.Leaderboard),
      },
      {
        path: 'profile',
        canActivate: [authGuard],
        loadComponent: () =>
          import('./features/profile/profile')
            .then(m => m.Profile),
      },
      {
        path: 'settings',
        loadComponent: () =>
          import('./features/settings/settings')
            .then(m => m.Settings),
      },
      {
        path: 'login',
        canActivate: [guestGuard],
        loadComponent: () =>
          import('./features/auth/login/login')
            .then(m => m.Login),
      },
      {
        path: 'register',
        canActivate: [guestGuard],
        loadComponent: () =>
          import('./features/auth/register/register')
            .then(m => m.Register),
      },
      {
        path: 'password-reset',
        canActivate: [guestGuard],
        loadComponent: () =>
          import('./features/auth/password-reset/password-reset')
            .then(m => m.PasswordReset),
      },
      {
        path: 'legacy-verification',
        canActivate: [guestGuard],
        loadComponent: () =>
          import('./features/auth/legacy-verification/legacy-verification')
            .then(m => m.LegacyVerification),
      },
      {
        path: '**',
        redirectTo: '',
      },
    ],
  },
];
