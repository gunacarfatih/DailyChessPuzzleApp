export type RushDuration = 180 | 300;

export interface RushStartRequest {
  durationSeconds: RushDuration;
}

export interface RushMoveRequest {
  operationId: string;
  puzzleId: number;
  version: number;
  move: string;
}

export interface RushPuzzle {
  puzzleId: number;
  fen: string;
  rating: number;
  playedMoves: string[];
  currentMoveIndex: number;
}

export interface RushSessionResponse {
  sessionId: string;
  durationSeconds: number;
  score: number;
  wrongMoves: number;
  startedAtUtc: string;
  deadlineUtc: string;
  status: number | string;
  version: number;
  puzzle: RushPuzzle | null;
  isCorrect: boolean | null;
  puzzleSolved: boolean;
  opponentMove: string | null;
  maximumWrongMoves?: number | null;
}

export interface RushLeaderboardEntry {
  rank: number;
  publicId: string;
  username: string;
  countryCode: string | null;
  score: number;
}

export interface RushLeaderboardResponse {
  durationSeconds: number;
  period: string;
  countryCode: string | null;
  entries: RushLeaderboardEntry[];
  currentUser: RushLeaderboardEntry | null;
}

export interface RushLeaderboardRequest {
  durationSeconds?: RushDuration;
  period?: string;
  country?: string;
  limit?: number;
}

export interface RushStatsResponse {
  durationSeconds: number;
  totalGames: number;
  bestScore: number;
  totalSolved: number;
  totalWrongMoves: number;
  averageScore: number;
}

export interface RushHistoryEntry {
  sessionId: string;
  durationSeconds: number;
  score: number;
  wrongMoves: number;
  completionReason: number | string;
  startedAtUtc: string;
  completedAtUtc: string;
}

export interface RushHistoryResponse {
  page: number;
  pageSize: number;
  totalCount: number;
  entries: RushHistoryEntry[];
}

export interface RushHistoryRequest {
  durationSeconds?: RushDuration;
  page?: number;
  pageSize?: number;
}