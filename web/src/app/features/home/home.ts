import { TranslocoPipe } from '@jsverse/transloco';
import {
  Component,
  effect,
  inject,
  untracked,
} from '@angular/core';

import { RouterLink } from '@angular/router';

import { Chessboard } from '../../shared/components/chessboard/chessboard';

import { BonusAvailability } from '../../core/services/bonus-availability';
import { AuthSessionStore } from '../../core/services/auth-session-store';

@Component({
  selector: 'app-home',
  imports: [TranslocoPipe, RouterLink, Chessboard],
  providers: [BonusAvailability],
  templateUrl: './home.html',
  styleUrl: './home.scss',
})
export class Home {
  readonly bonus = inject(BonusAvailability);
  readonly auth = inject(AuthSessionStore);

  protected readonly statistics = [
    { label: 'totalScore', value: '—', icon: '☆' },
    { label: 'solvedPuzzles', value: '—', icon: '♞' },
    { label: 'currentStreak', value: '—', icon: '♜' },
  ];

  constructor() {
    effect(() => {
      this.auth.generation();

      untracked(() => {
        void this.bonus.refresh();
      });
    });
  }

  refreshBonus(): void {
    void this.bonus.refresh();
  }
}