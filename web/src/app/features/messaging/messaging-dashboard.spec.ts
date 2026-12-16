import { signal } from '@angular/core';
import { MessagingDashboard } from './messaging-dashboard';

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
