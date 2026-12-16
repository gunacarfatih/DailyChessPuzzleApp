import type { SocialTargetRequest } from './friendship';

// ==================================================
// ENUMS
// ==================================================

export type BattleDuration = 180 | 300;

export enum BattleActionType {
  Move = 1,
  Skip = 2,
  Forfeit = 3,
}

export enum BattleCompletionReason {
  TimeExpired = 1,
  PlayerForfeit = 2,
  ReconnectTimeout = 3,
  BothDisconnected = 4,
  ServerFailure = 5,
  PuzzlePoolExhausted = 6,
}

export enum BattleInvitationStatus {
  Pending = 1,
  Accepted = 2,
  Rejected = 3,
  Cancelled = 4,
  Expired = 5,
}

export enum BattleMatchStatus {
  Waiting = 1,
  Active = 2,
  Completed = 3,
  Cancelled = 4,
}

export enum BattleMatchType {
  Ranked = 1,
  Friendly = 2,
  RankedFriendly = 3,
}

export enum BattleOutcome {
  Win = 1,
  Loss = 2,
  Draw = 3,
  Cancelled = 4,
}

export enum BattleQueueStatus {
  Queued = 1,
  AlreadyQueued = 2,
  AlreadyInMatch = 3,
  Cancelled = 4,
  NotFound = 5,
  Matched = 6,
  Conflict = 7,
}

// ==================================================
// GAMEPLAY
// ==================================================

export interface BattleActionRequest {
  operationId: string;
  version: number;
  puzzleId: number;
  puzzlePosition: number;
  currentMoveIndex: number;
  action: BattleActionType;
  move?: string | null;
}

export interface BattlePlayerDto {
  publicId: string;
  rating: number;
  score: number;
  solvedCount: number;
  skippedCount: number;
  wrongMoves: number;
  puzzlePosition: number;
  isConnected: boolean;
  isForfeited: boolean;
  isPuzzleSequenceExhausted: boolean;
  actionVersion: number;
}

export interface BattlePuzzleDto {
  puzzleId: number;
  position: number;
  fen: string;
  rating: number;
  playedMoves: string[];
  currentMoveIndex: number;
  wrongMoves: number;
  remainingScore: number;
}

export interface BattleSessionResponse {
  matchId: string;
  type: BattleMatchType;
  status: BattleMatchStatus;
  durationSeconds: number;
  version: number;
  serverTimeUtc: string;
  createdAtUtc: string;
  startedAtUtc: string | null;
  deadlineUtc: string | null;
  completedAtUtc: string | null;
  reconnectDeadlineUtc: string | null;
  player: BattlePlayerDto;
  opponent: BattlePlayerDto;
  puzzle: BattlePuzzleDto | null;
  outcome: BattleOutcome | null;
  completionReason: BattleCompletionReason | null;
  isCorrect: boolean | null;
  puzzleSolved: boolean;
  opponentMove: string | null;
  scoreChange: number;
  isRatingFinalized?: boolean;
  ratingBefore?: number | null;
  ratingAfter?: number | null;
  ratingChange?: number | null;
}

// ==================================================
// MATCHMAKING
// ==================================================

export interface BattleQueueRequest {
  durationSeconds: BattleDuration;
}

export interface BattleQueueTicketDto {
  ticketId: string;
  rating: number;
  durationSeconds: number;
  enqueuedAtUtc: string;
}

export interface BattleQueueResponse {
  status: BattleQueueStatus;
  entry: BattleQueueTicketDto | null;
}

// ==================================================
// INVITATIONS
// ==================================================

export interface BattleInvitationRequest {
  username: string;
  publicId: string;
  durationSeconds: BattleDuration;
  matchType: BattleMatchType;
  conversationId?: string | null;
  rematchOfId?: string | null;
}

export interface BattleSendInvitationRequest {
  target: SocialTargetRequest;
  invitation: BattleInvitationRequest;
}

export interface BattleInvitationDto {
  invitationId: string;
  senderPublicId: string | null;
  recipientPublicId: string | null;
  matchType: BattleMatchType;
  status: BattleInvitationStatus;
  durationSeconds: number;
  createdAtUtc: string;
  expiresAtUtc: string;
  respondedAtUtc: string | null;
  matchId: string | null;
  conversationId: string | null;
  rematchOfId: string | null;
  version: number;
}

// ==================================================
// PROFILE
// ==================================================

export interface BattleProfileDto {
  rating: number;
  peakRating: number;

  rankedWins: number;
  rankedLosses: number;
  rankedDraws: number;
  rankedMatches: number;
  rankedWinRate: number;

  rankedFriendlyWins: number;
  rankedFriendlyLosses: number;
  rankedFriendlyDraws: number;
  rankedFriendlyMatches: number;
  rankedFriendlyWinRate: number;

  friendlyWins: number;
  friendlyLosses: number;
  friendlyDraws: number;
  friendlyMatches: number;
  friendlyWinRate: number;

  currentWinStreak: number;
  bestWinStreak: number;

  totalSolvedPuzzles: number;
  totalSkippedPuzzles: number;
  totalWrongMoves: number;
  totalCorrectMoves: number;

  accuracy: number;
}

export interface BattleRatingQuotaDto {
  dailyLimit: number;
  completedMatches: number;
  reservedMatches: number;
  remainingMatches: number;
  ratingDay: string;
  resetsAtUtc: string;
}

// ==================================================
// HISTORY
// ==================================================

export interface BattleHistoryItemDto {
  matchId: string;
  type: BattleMatchType;
  outcome: BattleOutcome;
  completionReason: BattleCompletionReason;
  durationSeconds: number;
  opponentPublicId: string | null;
  opponentUsername: string | null;
  score: number;
  opponentScore: number;
  solvedCount: number;
  skippedCount: number;
  wrongMoves: number;
  ratingBefore: number;
  ratingAfter: number;
  ratingChange: number;
  isForfeit: boolean;
  completedAtUtc: string;
}

export interface BattleHistoryQuery {
  page?: number;
  pageSize?: number;
  type?: BattleMatchType;
}

// ==================================================
// SIGNALR
// ==================================================

export interface BattleChangedDto {
  matchId: string;
  version: number;
  status: BattleMatchStatus;
}

// ==================================================
// MESSAGING INTEGRATION
// ==================================================

export interface BattleInvitationMessagePayload {
  invitationId: string;
  senderPublicId: string;
  recipientPublicId: string;
  matchType: BattleMatchType;
  durationSeconds: number;
  expiresAtUtc: string;
}

export interface BattleResultMessagePayload {
  matchId: string;
  playerAPublicId: string;
  playerBPublicId: string;
  matchType: BattleMatchType;
  durationSeconds: number;
  winnerPublicId: string | null;
  playerAScore: number;
  playerBScore: number;
  playerARatingChange: number;
  playerBRatingChange: number;
  completionReason: BattleCompletionReason;
  completedAtUtc: string;
}
