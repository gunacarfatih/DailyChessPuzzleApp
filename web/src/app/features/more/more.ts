import { computed } from '@angular/core';
import { FriendshipStore } from '../../core/services/friendship-store';
import { MessagingStore } from '../../core/services/messaging-store';

import {
  ChangeDetectionStrategy,
  Component,
  inject,
} from '@angular/core';

import { RouterLink } from '@angular/router';
import { AuthSessionStore } from '../../core/services/auth-session-store';

@Component({
  selector: 'app-more',
  imports: [RouterLink],
  templateUrl: './more.html',
  styleUrl: './more.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class More {
  readonly session = inject(AuthSessionStore);

  private readonly friends = inject(FriendshipStore);
  private readonly messaging = inject(MessagingStore);

  readonly friendRequestCount = computed(() =>
    this.session.isAuthenticated()
      ? this.friends.incomingItems().length
      : 0,
  );

  readonly messageCount = computed(() =>
    this.session.isAuthenticated()
      ? this.messaging.unreadCount()
        + this.messaging.pendingRequestCount()
      : 0,
  );

  notificationCount(route: string): number {
    if (route === '/friends') {
      return this.friendRequestCount();
    }

    if (route === '/messages') {
      return this.messageCount();
    }

    return 0;
  }

  readonly items = [
    {
      title: 'Profil',
      description: 'Hesabın, başarıların ve oyuncu istatistiklerin.',
      icon: '♔',
      route: '/profile',
      requiresAuth: true,
    },
    {
      title: 'Arkadaşlar',
      description: 'Arkadaşlarını ve arkadaşlık isteklerini yönet.',
      icon: '♙',
      route: '/friends',
      requiresAuth: true,
    },
    {
      title: 'Mesajlar',
      description: 'Sohbetlerini ve mesaj isteklerini görüntüle.',
      icon: '✉',
      route: '/messages',
      requiresAuth: true,
    },
    {
      title: 'Ayarlar',
      description: 'Uygulama tercihlerini düzenle.',
      icon: '⚙',
      route: '/settings',
      requiresAuth: false,
    },
  ] as const;
}
