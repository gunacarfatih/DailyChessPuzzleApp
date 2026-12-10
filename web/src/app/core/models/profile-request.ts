export const PROFILE_DEFAULT_PAGE_SIZE = 20;
export const PROFILE_MAX_PAGE_SIZE = 50;
export const PROFILE_MAX_PAGE = 10000;

export interface ProfileHistoryRequest {
  readonly page?: number;
  readonly pageSize?: number;
}

export function isProfilePage(value: unknown): value is number {
  return typeof value === 'number'
    && Number.isSafeInteger(value)
    && value >= 1
    && value <= PROFILE_MAX_PAGE;
}

export function isProfilePageSize(
  value: unknown,
): value is number {
  return typeof value === 'number'
    && Number.isSafeInteger(value)
    && value >= 1
    && value <= PROFILE_MAX_PAGE_SIZE;
}

export function isProfileAttemptId(
  value: unknown,
): value is number {
  return typeof value === 'number'
    && Number.isSafeInteger(value)
    && value >= 1
    && value <= 2147483647;
}

export function isProfileHistoryRequest(
  request: ProfileHistoryRequest,
): boolean {
  return isProfilePage(request.page ?? 1)
    && isProfilePageSize(
      request.pageSize ?? PROFILE_DEFAULT_PAGE_SIZE,
    );
}