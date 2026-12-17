import {
  DestroyRef,
  effect,
  inject,
  Injectable,
  untracked,
} from '@angular/core';

import {
  MessagingEventType,
} from '../models/messaging';

import type {
  MessagingEvent,
} from '../models/messaging';

import {
  SocialRealtimeEventType,
} from '../models/social-realtime-event';

import {
  AuthSessionStore,
} from './auth-session-store';

import {
  MessagingStore,
} from './messaging-store';

import {
  SocialSignalr,
} from './social-signalr';

interface RefreshWork {
  inbox: boolean;
  requests: boolean;
  unread: boolean;
  conversation: boolean;
  messages: boolean;
  history: boolean;
  receipts: boolean;
  typing: boolean;
}

function emptyWork(): RefreshWork {
  return {
    inbox: false,
    requests: false,
    unread: false,
    conversation: false,
    messages: false,
    history: false,
    receipts: false,
    typing: false,
  };
}

@Injectable({ providedIn: 'root' })
export class MessagingRealtime {
  private readonly auth = inject(AuthSessionStore);
  private readonly store = inject(MessagingStore);
  private readonly social = inject(SocialSignalr);
  private readonly destroyRef = inject(DestroyRef);

  private work = emptyWork();
  private timer: ReturnType<typeof setTimeout> | null = null;

  private running = false;
  private retryDelay = 1000;
  private workConversationVersion = -1;
  private destroyed = false;

  private generation = this.auth.generation();

  constructor() {
    const events = this.social.messagingEvents$.subscribe(
      event => this.onEvent(event),
    );

    const socialEvents = this.social.events$.subscribe(
      event => {
        if (event.type === SocialRealtimeEventType.MessagesChanged) {
          this.invalidateAll();
        }
      },
    );

    const restored = this.social.restored$.subscribe(
      () => this.invalidateAll(),
    );

    effect(() => {
      const generation = this.auth.generation();
      const authenticated = this.auth.isAuthenticated();

      untracked(() => {
        if (
          generation !== this.generation ||
          !authenticated
        ) {
          this.generation = generation;
          this.work = emptyWork();
          this.retryDelay = 1000;
          this.workConversationVersion = -1;
          this.cancelTimer();
        }
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.cancelTimer();
      this.work = emptyWork();

      events.unsubscribe();
      socialEvents.unsubscribe();
      restored.unsubscribe();
    });
  }

  private usable(): boolean {
    return (
      !this.destroyed &&
      this.auth.isAuthenticated() &&
      this.generation === this.auth.generation()
    );
  }

  private alignConversationWork(): void {
    const version = this.store.conversationContextVersion;

    if (version === this.workConversationVersion) {
      return;
    }

    this.workConversationVersion = version;

    this.work.conversation = false;
    this.work.messages = false;
    this.work.history = false;
    this.work.receipts = false;
    this.work.typing = false;
  }

  private onEvent(event: MessagingEvent): void {
    if (!this.usable()) {
      return;
    }

    this.alignConversationWork();

    const active =
      this.store.activeConversationId() ===
      event.conversationId;

    switch (event.type) {
      case MessagingEventType.MessageCreated:
        this.work.inbox = true;
        this.work.unread = true;

        if (active) {
          this.work.messages = true;
        }
        break;

      case MessagingEventType.MessageEdited:
      case MessagingEventType.MessageDeleted:
        this.work.inbox = true;
        this.work.unread = true;

        if (active) {
          this.work.conversation = true;
          this.work.messages = true;
          this.work.history = true;
        }
        break;

      case MessagingEventType.ReceiptChanged:
        if (active) {
          this.work.receipts = true;
        }
        break;

      case MessagingEventType.MessageRequestChanged:
        this.work.requests = true;
        this.work.inbox = true;
        this.work.unread = true;

        if (active) {
          this.work.conversation = true;
        }
        break;

      case MessagingEventType.ConversationChanged:
        this.work.inbox = true;
        this.work.unread = true;

        if (active) {
          this.work.conversation = true;
          this.work.messages = true;
          this.work.history = true;
          this.work.receipts = true;
        }
        break;

      case MessagingEventType.TypingChanged:
        if (active) {
          this.work.typing = true;
        }
        break;

      case MessagingEventType.UnreadCountChanged:
        this.work.unread = true;
        break;
    }

    this.schedule();
  }

  invalidateAll(): void {
    if (!this.usable()) {
      return;
    }

    this.alignConversationWork();

    this.work = {
      inbox: true,
      requests: true,
      unread: true,
      conversation: true,
      messages: true,
      history: true,
      receipts: true,
      typing: true,
    };

    this.schedule();
  }

  private hasWork(): boolean {
    return Object.values(this.work).some(Boolean);
  }

  private cancelTimer(): void {
    if (this.timer !== null) {
      clearTimeout(this.timer);
      this.timer = null;
    }
  }

  private schedule(delay = 250): void {
    if (
      !this.usable() ||
      !this.hasWork() ||
      this.running ||
      this.timer !== null
    ) {
      return;
    }

    this.timer = setTimeout(() => {
      this.timer = null;
      void this.flush();
    }, delay);
  }

  private async flush(): Promise<void> {
    if (
      !this.usable() ||
      this.running ||
      !this.hasWork()
    ) {
      return;
    }

    if (
      this.store.busy() ||
      this.store.queueRunning() ||
      this.store.loadingHistory() ||
      this.store.synchronizing()
    ) {
      this.schedule(500);
      return;
    }

    this.alignConversationWork();

    if (!this.hasWork()) {
      return;
    }

    const generation = this.generation;
    const conversationVersion =
      this.store.conversationContextVersion;

    const conversationId =
      this.store.activeConversationId();

    const work = this.work;
    this.work = emptyWork();
    this.running = true;

    const current = () =>
      this.usable() &&
      generation === this.generation;

    const sameConversation = () =>
      current() &&
      conversationId !== null &&
      conversationVersion ===
        this.store.conversationContextVersion &&
      conversationId ===
        this.store.activeConversationId();

    const retry = emptyWork();

    try {
      const tasks: Promise<unknown>[] = [];

      if (work.inbox) {
        tasks.push(
          this.store.loadConversations().then(result => {
            retry.inbox = result === null;
          }),
        );
      }

      if (work.unread) {
        tasks.push(
          this.store.loadUnread().then(result => {
            retry.unread = result === null;
          }),
        );
      }

      if (work.requests) {
        tasks.push(
          Promise.all([
            this.store.loadIncomingRequests(),
            this.store.loadOutgoingRequests(),
          ]).then(results => {
            retry.requests = results.some(
              result => result === null,
            );
          }),
        );
      }

      await Promise.all(tasks);

      if (!sameConversation()) {
        return;
      }

      if (work.conversation) {
        retry.conversation =
          (await this.store.loadConversation()) === null;
      }

      if (!sameConversation()) {
        return;
      }

      if (work.messages) {
        retry.messages =
          !(await this.store.synchronizeAllMessages());
      }

      if (!sameConversation()) {
        return;
      }

      if (work.history) {
        retry.history =
          !(await this.store.refreshLoadedMessages());
      }

      if (!sameConversation()) {
        return;
      }

      if (work.receipts) {
        retry.receipts =
          (await this.store.loadReceipts()) === null;
      }

      if (!sameConversation()) {
        return;
      }

      if (work.typing) {
        retry.typing =
          (await this.store.loadTyping()) === null;
      }
    } catch {
      Object.assign(retry, work);
    } finally {
      if (current()) {
        this.work.inbox ||= retry.inbox;
        this.work.requests ||= retry.requests;
        this.work.unread ||= retry.unread;

        if (sameConversation()) {
          this.work.conversation ||= retry.conversation;
          this.work.messages ||= retry.messages;
          this.work.history ||= retry.history;
          this.work.receipts ||= retry.receipts;
          this.work.typing ||= retry.typing;
        }
      }

      this.running = false;

      if (current()) {
        const failed = Object.values(retry).some(Boolean);

        this.retryDelay = failed
          ? Math.min(this.retryDelay * 2, 30000)
          : 1000;
      }

      if (this.usable() && this.hasWork()) {
        this.schedule(
          Object.values(retry).some(Boolean)
            ? this.retryDelay
            : 250,
        );
      }
    }
  }
}
