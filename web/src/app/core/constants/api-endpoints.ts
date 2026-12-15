export const ApiEndpoints = {
  auth: {
    register: '/api/auth/register',
    login: '/api/auth/web/login',
    refresh: '/api/auth/web/refresh',
    logout: '/api/auth/web/logout',

    registrationVerify: '/api/auth/registration/verify',
    registrationResend: '/api/auth/registration/resend',

    legacyVerificationRequest:
      '/api/auth/legacy-verification/request',

    legacyVerificationConfirm:
      '/api/auth/legacy-verification/confirm',

    emailChangeRequest: '/api/auth/email/change/request',
    emailChangeConfirm: '/api/auth/email/change/confirm',

    passwordResetRequest: '/api/auth/password/reset/request',
    passwordReset: '/api/auth/password/reset',

    linkGoogle: '/api/auth/link-google',
    setPassword: '/api/auth/set-password',
    changePassword: '/api/auth/change-password',

    accountDeleteCode: '/api/auth/account/delete-code',
    accountDelete: '/api/auth/account',
  },

  puzzle: {
    today: '/api/puzzle/today',
    start: '/api/puzzle/session/start',
    move: '/api/puzzle/move',
    hint: '/api/puzzle/hint',

    reset: (id: number) =>
      `/api/puzzle/session/${id}/reset`,

    status: (id: number) =>
      `/api/puzzle/session/${id}/status`,
  },

  bonus: {
    puzzle: '/api/puzzle/bonus',
    start: '/api/puzzle/bonus/start',
    move: '/api/puzzle/bonus/move',
    hint: '/api/puzzle/bonus/hint',
    submit: '/api/puzzle/bonus/submit',
  },

  battle: {
    active: '/api/battle/active',

    match: (matchId: string) =>
      `/api/battle/matches/${encodeURIComponent(matchId)}`,

    ready: (matchId: string) =>
      `/api/battle/matches/${encodeURIComponent(matchId)}/ready`,

    actions: (matchId: string) =>
      `/api/battle/matches/${encodeURIComponent(matchId)}/actions`,

    queue: '/api/battle/queue',

    cancelQueue: (ticketId: string) =>
      `/api/battle/queue/${encodeURIComponent(ticketId)}`,

    invitations: '/api/battle/invitations',

    incomingInvitations: '/api/battle/invitations/incoming',
    outgoingInvitations: '/api/battle/invitations/outgoing',

    invitation: (invitationId: string) =>
      `/api/battle/invitations/${encodeURIComponent(invitationId)}`,

    acceptInvitation: (invitationId: string) =>
      `/api/battle/invitations/${encodeURIComponent(invitationId)}/accept`,

    rejectInvitation: (invitationId: string) =>
      `/api/battle/invitations/${encodeURIComponent(invitationId)}/reject`,

    cancelInvitation: (invitationId: string) =>
      `/api/battle/invitations/${encodeURIComponent(invitationId)}/cancel`,

    profile: '/api/battle/profile',
    history: '/api/battle/profile/history',

    hub: '/hubs/battle',
  },

  messaging: {
    conversations: '/api/messaging/conversations',
    openConversation: '/api/messaging/conversations/open',

    conversation: (id: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}`,

    mute: (id: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/mute`,

    clear: (id: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/clear`,

    messages: (id: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/messages`,

    sync: (id: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/messages/sync`,

    message: (id: string, messageId: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/messages/${encodeURIComponent(messageId)}`,

    deleteForEveryone: (id: string, messageId: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/messages/${encodeURIComponent(messageId)}/delete-for-everyone`,

    deleteForSelf: (id: string, messageId: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/messages/${encodeURIComponent(messageId)}/self`,

    report: (id: string, messageId: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/messages/${encodeURIComponent(messageId)}/report`,

    requests: '/api/messaging/requests',
    incomingRequests: '/api/messaging/requests/incoming',
    outgoingRequests: '/api/messaging/requests/outgoing',

    acceptRequest: (id: string) =>
      `/api/messaging/requests/${encodeURIComponent(id)}/accept`,

    rejectRequest: (id: string) =>
      `/api/messaging/requests/${encodeURIComponent(id)}/reject`,

    cancelRequest: (id: string) =>
      `/api/messaging/requests/${encodeURIComponent(id)}/cancel`,

    receipts: (id: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/receipts`,

    delivered: (id: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/receipts/delivered`,

    read: (id: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/receipts/read`,

    typing: (id: string) =>
      `/api/messaging/conversations/${encodeURIComponent(id)}/typing`,

    unread: '/api/messaging/unread',
  },

  friendship: {
    friends: '/api/social/friends',
    removeFriend: '/api/social/friends/remove',

    friendRequests: '/api/social/friend-requests',
    incomingRequests: '/api/social/friend-requests/incoming',
    outgoingRequests: '/api/social/friend-requests/outgoing',

    acceptRequest: (requestId: string) =>
      `/api/social/friend-requests/${encodeURIComponent(requestId)}/accept`,

    rejectRequest: (requestId: string) =>
      `/api/social/friend-requests/${encodeURIComponent(requestId)}/reject`,

    cancelRequest: (requestId: string) =>
      `/api/social/friend-requests/${encodeURIComponent(requestId)}/cancel`,

    blocks: '/api/social/blocks',
    unblock: '/api/social/blocks/remove',

    searchUsers: '/api/social/users/search',
    relationship: '/api/social/users/relationship',
    presence: '/api/social/users/presence',
    reportUser: '/api/social/users/report',

    privacy: '/api/social/privacy',
    leaderboard: '/api/social/leaderboard',
  },

  practice: {
    start: '/api/practice/start',

    session: (sessionId: string) =>
      `/api/practice/${encodeURIComponent(sessionId)}`,

    action: (sessionId: string) =>
      `/api/practice/${encodeURIComponent(sessionId)}/action`,

    themes: '/api/practice/themes',
    stats: '/api/practice/stats',
    themeStats: '/api/practice/stats/themes',
    insights: '/api/practice/stats/insights',
    history: '/api/practice/history',
  },

  rush: {
    start: '/api/rush/start',

    session: (sessionId: string) =>
      `/api/rush/${encodeURIComponent(sessionId)}`,

    move: (sessionId: string) =>
      `/api/rush/${encodeURIComponent(sessionId)}/move`,

    leaderboard: '/api/rush/leaderboard',
    stats: '/api/rush/stats',
    history: '/api/rush/history',
  },

  leaderboard: {
    list: '/api/leaderboard',
  },

  profile: {
    details: '/api/profile',
    history: '/api/profile/history',

    watch: (attemptId: number) =>
      `/api/profile/history/${attemptId}/watch`,
  },

  users: {
    me: '/api/users/me',
    stats: '/api/users/me/stats',
  },

  health: {
    ready: '/health/ready',
  },
} as const;