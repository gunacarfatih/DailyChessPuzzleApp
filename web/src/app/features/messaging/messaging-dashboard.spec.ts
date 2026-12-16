import { signal } from '@angular/core';
import { MessagingDashboard } from './messaging-dashboard';

describe('MessagingDashboard composer', () => {
  it('opens menu above a bottom-edge trigger, inside the viewport', () => {
    const trigger = document.createElement('button');
    const menu = document.createElement('div');
    menu.togglePopover = vi.fn().mockReturnValue(true);
    menu.getBoundingClientRect = () => new DOMRect(0, 0, 180, 120);
    trigger.getBoundingClientRect = () => new DOMRect(0, innerHeight - 32, 32, 32);
    MessagingDashboard.prototype.toggleMessageMenu(trigger, menu);
    expect(parseInt(menu.style.left)).toBeGreaterThanOrEqual(8);
    expect(parseInt(menu.style.top) + 120).toBeLessThan(innerHeight - 32);
  });

  it('restores button focus immediately and preserves a new draft through acknowledgement', async () => {
    const input = document.createElement('textarea');
    const button = document.createElement('button');
    document.body.append(input, button);
    try {
      button.focus();
      const context = {
        composer: signal('first'), sending: signal(false), feedback: signal(''),
        auth: { generation: () => 1 }, stopTyping: vi.fn(), contextCurrent: () => true,
        messageComposer: () => ({ nativeElement: input }), focusComposer: vi.fn(),
        store: { canSend: () => true, activeConversationId: () => 'a',
          sendMessage: vi.fn().mockResolvedValue(true), loadReceipts: vi.fn() },
      };
      const send = () => MessagingDashboard.prototype.sendMessage.call(context as unknown as MessagingDashboard);
      const pending = send();
      expect(document.activeElement).toBe(input);
      context.composer.set('second');
      await send();
      await pending;
      expect(context.composer()).toBe('second');
      expect(context.store.sendMessage).toHaveBeenCalledTimes(1);
      expect(document.activeElement).toBe(input);
    } finally {
      input.remove();
      button.remove();
    }
  });
});

describe('MessagingDashboard battle invitations', () => {
  function create() {
    return {
      battleInvitationLocked: signal(false),
      activeConversation: signal<unknown>({
        otherUser: { username: 'Player' },
      }),
      battleInvitationFeedback: signal('previous'),
      battleInvitationOpen: signal(false),
      battleInvitationDuration: signal(180),
    };
  }

  function toggle(context: ReturnType<typeof create>) {
    MessagingDashboard.prototype.toggleBattleInvitation.call(
      context as unknown as MessagingDashboard,
    );
  }

  it('opens the invitation panel', () => {
    const context = create();

    toggle(context);

    expect(context.battleInvitationOpen()).toBe(true);
  });

  it('closes an open invitation panel', () => {
    const context = create();

    toggle(context);
    toggle(context);

    expect(context.battleInvitationOpen()).toBe(false);
  });

  it('clears previous invitation feedback', () => {
    const context = create();

    toggle(context);

    expect(context.battleInvitationFeedback()).toBe('');
  });

  it('prevents opening while locked', () => {
    const context = create();
    context.battleInvitationLocked.set(true);

    toggle(context);

    expect(context.battleInvitationOpen()).toBe(false);
  });

  it('prevents opening without a conversation', () => {
    const context = create();
    context.activeConversation.set(null);

    toggle(context);

    expect(context.battleInvitationOpen()).toBe(false);
  });

  it('prevents opening without another user', () => {
    const context = create();
    context.activeConversation.set({ otherUser: null });

    toggle(context);

    expect(context.battleInvitationOpen()).toBe(false);
  });

  it('allows supported invitation durations', () => {
    const context = create();

    MessagingDashboard.prototype.selectBattleDuration.call(
      context as unknown as MessagingDashboard, 300,
    );

    expect(context.battleInvitationDuration()).toBe(300);
  });

  it('prevents duration changes while locked', () => {
    const context = create();
    context.battleInvitationLocked.set(true);

    MessagingDashboard.prototype.selectBattleDuration.call(
      context as unknown as MessagingDashboard, 300,
    );

    expect(context.battleInvitationDuration()).toBe(180);
  });
});
