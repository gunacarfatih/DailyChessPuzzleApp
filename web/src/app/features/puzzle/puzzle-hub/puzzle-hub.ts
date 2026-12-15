import { TranslocoPipe } from '@jsverse/transloco';
import {
  ChangeDetectionStrategy,
  Component,
  inject,
} from '@angular/core';

import { RouterLink } from '@angular/router';
import { AuthSessionStore } from '../../../core/services/auth-session-store';

@Component({
  selector: 'app-puzzle-hub',
  imports: [TranslocoPipe, RouterLink],
  templateUrl: './puzzle-hub.html',
  styleUrl: './puzzle-hub.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class PuzzleHub {
  readonly session = inject(AuthSessionStore);

  readonly modes = [
    {
      title: 'webHubDailyTitle',
      description: 'webHubDailyDescription',
      icon: '♟',
      route: '/puzzle/daily',
      requiresAuth: false,
    },
    {
      title: 'webHubBonusTitle',
      description: 'webHubBonusDescription',
      icon: '★',
      route: '/puzzle/bonus',
      requiresAuth: true,
    },
    {
      title: 'webHubRushTitle',
      description: 'webHubRushDescription',
      icon: '⚡',
      route: '/rush',
      requiresAuth: false,
    },
    {
      title: 'webHubPracticeTitle',
      description: 'webHubPracticeDescription',
      icon: '♞',
      route: '/practice',
      requiresAuth: false,
    },
    {
      title: 'webHubBattleTitle',
      description: 'webHubBattleDescription',
      icon: '⚔',
      route: '/battle',
      requiresAuth: true,
    },
  ] as const;
}
