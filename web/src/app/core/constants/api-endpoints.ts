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