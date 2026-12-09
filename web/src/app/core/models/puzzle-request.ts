export interface PuzzleOperationRequest {
  readonly sessionId: number;
  readonly expectedMoveIndex: number;
  readonly operationId: string;
}

export interface PuzzleMoveRequest
  extends PuzzleOperationRequest {
  readonly uci: string;
}

export interface PuzzleHintRequest
  extends PuzzleOperationRequest {}

export function isOperationId(
  value: unknown,
): value is string {
  return (
    typeof value === 'string' &&
    value.length === 36 &&
    /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i
      .test(value) &&
    value !== '00000000-0000-0000-0000-000000000000'
  );
}

export function createOperationId(): string {
  return crypto.randomUUID();
}