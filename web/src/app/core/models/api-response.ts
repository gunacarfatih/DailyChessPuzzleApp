export interface ApiResponse<T> {
  readonly success: boolean;
  readonly message?: string | null;
  readonly status?: number | null;
  readonly data?: T | null;
  readonly errors?: readonly unknown[] | null;
  readonly errorCode?: string | null;
  readonly traceId?: string | null;
  readonly timestamp?: string | null;
}

export function isApiResponse(
  value: unknown
): value is ApiResponse<unknown> {
  return (
    typeof value === 'object' &&
    value !== null &&
    'success' in value &&
    typeof value.success === 'boolean'
  );
}