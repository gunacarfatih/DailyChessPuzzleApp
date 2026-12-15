import {
  ChangeDetectionStrategy,
  Component,
  inject,
} from '@angular/core';

import { RouterLink } from '@angular/router';
import { AuthSessionStore } from '../../../core/services/auth-session-store';

@Component({
  selector: 'app-puzzle-hub',
  imports: [RouterLink],
  templateUrl: './puzzle-hub.html',
  styleUrl: './puzzle-hub.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class PuzzleHub {
  readonly session = inject(AuthSessionStore);

  readonly modes = [
    {
      title: 'Günlük Bulmaca',
      description: 'Her gün yeni bir satranç bulmacası çöz.',
      icon: '♟',
      route: '/puzzle/daily',
      requiresAuth: false,
    },
    {
      title: 'Bonus Bulmaca',
      description: 'Günlük bulmacanın ardından bonus mücadeleye katıl.',
      icon: '★',
      route: '/puzzle/bonus',
      requiresAuth: true,
    },
    {
      title: 'Puzzle Rush',
      description: 'Sınırlı sürede mümkün olduğunca çok bulmaca çöz.',
      icon: '⚡',
      route: '/rush',
      requiresAuth: false,
    },
    {
      title: 'Puzzle Practice',
      description: 'Farklı zorluk seviyelerinde ve temalarda pratik yap.',
      icon: '♞',
      route: '/practice',
      requiresAuth: false,
    },
    {
      title: 'Puzzle Battle',
      description: 'Diğer oyuncularla gerçek zamanlı mücadele et.',
      icon: '⚔',
      route: '/battle',
      requiresAuth: true,
    },
  ] as const;
}
