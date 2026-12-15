export type PracticeDifficulty = number | string;
export type PracticeActionType = number | string;
export type PracticeSessionStatus = number | string;
export type PracticePuzzleOutcome = number | string;

export interface PracticeStartRequest {
  difficulty: PracticeDifficulty | null;
  themes: string[];
}

export interface PracticeActionRequest {
  operationId: string;
  version: number;
  puzzleId: number;
  action: PracticeActionType;
  move?: string | null;
}

export interface PracticePuzzle {
  puzzleId: number;
  fen: string;
  rating: number;
  playedMoves: string[];
  currentMoveIndex: number;
  wrongMoves: number;
  hintCount: number;
  outcome: PracticePuzzleOutcome | null;
}

export interface PracticeSessionResponse {
  sessionId: string;
  version: number;
  status: PracticeSessionStatus;
  difficulty: PracticeDifficulty | null;
  themes: string[];
  solvedCount: number;
  perfectCount: number;
  skippedCount: number;
  revealedCount: number;
  totalWrongMoves: number;
  totalCorrectMoves: number;
  totalHints: number;
  puzzle: PracticePuzzle | null;
  isCorrect?: boolean | null;
  opponentMove?: string | null;
  hintMove?: string | null;
  solution?: string[] | null;
}

export interface PracticeStatsResponse {
  totalAttempts: number;
  solvedCount: number;
  perfectCount: number;
  skippedCount: number;
  revealedCount: number;
  correctMoves: number;
  wrongMoves: number;
  hintCount: number;
  accuracy: number;
  solveRate: number;
  averageSolveSeconds: number;
  totalPracticeSeconds: number;
}

export interface PracticeThemeStatsResponse {
  theme: string;
  attempts: number;
  solved: number;
  perfect: number;
  solveRate: number;
  accuracy: number;
}

export interface PracticeThemeInsightsResponse {
  minimumAttempts: number;
  eligibleThemeCount: number;
  hasSufficientData: boolean;
  strongestThemes: PracticeThemeStatsResponse[];
  weakestThemes: PracticeThemeStatsResponse[];
}

export interface PracticeHistoryItem {
  attemptId: string;
  sessionId: string;
  puzzleId: number;
  rating: number;
  themes: string;
  outcome: PracticePuzzleOutcome;
  wrongMoves: number;
  correctMoves: number;
  hintCount: number;
  durationMilliseconds: number;
  startedAtUtc: string;
  completedAtUtc: string;
}

export interface PracticeHistoryResponse {
  page: number;
  pageSize: number;
  totalCount: number;
  hasNextPage: boolean;
  items: PracticeHistoryItem[];
}

export interface PracticeHistoryRequest {
  page?: number;
  pageSize?: number;
  outcome?: PracticePuzzleOutcome;
}