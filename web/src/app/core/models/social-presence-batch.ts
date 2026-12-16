import { SocialPresenceStatus } from './friendship';

export interface SocialPresenceBatchItem {
  readonly publicId: string;
  readonly status: SocialPresenceStatus;
}

export function isSocialPresenceBatch(
  value: unknown,
): value is readonly SocialPresenceBatchItem[] {
  if (!Array.isArray(value) || value.length > 50) {
    return false;
  }

  const seen = new Set<string>();

  return value.every(item => {
    if (typeof item !== 'object' || item === null) {
      return false;
    }

    const record = item as Record<string, unknown>;
    const publicId = record['publicId'];
    const status = record['status'];

    if (
      typeof publicId !== 'string' ||
      publicId.length !== 43 ||
      typeof status !== 'number' ||
      !Number.isInteger(status) ||
      status < 0 ||
      status > 3 ||
      seen.has(publicId)
    ) {
      return false;
    }

    seen.add(publicId);
    return true;
  });
}

export function isPresenceOnline(
  status: SocialPresenceStatus | undefined,
): boolean {
  return status === SocialPresenceStatus.Online ||
    status === SocialPresenceStatus.InGame;
}