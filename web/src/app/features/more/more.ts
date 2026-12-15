import { TranslocoPipe } from '@jsverse/transloco';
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
  imports: [TranslocoPipe, RouterLink],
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
      title: 'webMoreProfileTitle',
      description: 'webMoreProfileDescription',
      icon: '♔',
      route: '/profile',
      requiresAuth: true,
    },
    {
      title: 'webMoreFriendsTitle',
      description: 'webMoreFriendsDescription',
      icon: '♙',
      route: '/friends',
      requiresAuth: true,
    },
    {
      title: 'webMoreMessagesTitle',
      description: 'webMoreMessagesDescription',
      icon: '✉',
      route: '/messages',
      requiresAuth: true,
    },
    {
      title: 'webMoreSettingsTitle',
      description: 'webMoreSettingsDescription',
      icon: '⚙',
      route: '/settings',
      requiresAuth: false,
    },
  ] as const;
}
