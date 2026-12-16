import { MessageType } from '../../core/models/messaging';
import type { MessageResponse } from '../../core/models/messaging';

export function getBattleInvitationId(
  message: MessageResponse,
): string | null {
  if (
    message.type !== MessageType.BattleInvite
    || message.deletedForEveryoneAtUtc
    || !message.systemPayloadJson
  ) {
    return null;
  }

  try {
    const payload: unknown = JSON.parse(
      message.systemPayloadJson,
    );

    if (
      typeof payload !== 'object'
      || payload === null
      || !('invitationId' in payload)
    ) {
      return null;
    }

    const id = payload.invitationId;

    return typeof id === 'string'
      && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(id)
      ? id
      : null;
  } catch {
    return null;
  }
}
