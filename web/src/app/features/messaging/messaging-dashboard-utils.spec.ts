import { MessageType } from '../../core/models/messaging';
import type { MessageResponse } from '../../core/models/messaging';

import { getBattleInvitationId } from './messaging-dashboard-utils';

describe('getBattleInvitationId', () => {
  const id = '12345678-1234-4234-8234-123456789abc';

  function message(
    overrides: Partial<MessageResponse> = {},
  ): MessageResponse {
    return {
      type: MessageType.BattleInvite,
      deletedForEveryoneAtUtc: null,
      systemPayloadJson: JSON.stringify({
        invitationId: id,
      }),
      ...overrides,
    } as MessageResponse;
  }

  it('extracts a valid invitation identifier', () => {
    expect(getBattleInvitationId(message())).toBe(id);
  });

  it('accepts uppercase hexadecimal identifiers', () => {
    const uppercase = id.toUpperCase();

    expect(getBattleInvitationId(message({
      systemPayloadJson: JSON.stringify({
        invitationId: uppercase,
      }),
    }))).toBe(uppercase);
  });

  it('accepts additional payload properties', () => {
    expect(getBattleInvitationId(message({
      systemPayloadJson: JSON.stringify({
        invitationId: id,
        durationSeconds: 180,
      }),
    }))).toBe(id);
  });

  it('rejects non-invitation message types', () => {
    expect(getBattleInvitationId(message({
      type: 999 as MessageType,
    }))).toBeNull();
  });

  it('rejects deleted invitations', () => {
    expect(getBattleInvitationId(message({
      deletedForEveryoneAtUtc: '2026-12-16T09:00:00Z',
    }))).toBeNull();
  });

  it('rejects missing payloads', () => {
    expect(getBattleInvitationId(message({
      systemPayloadJson: null,
    }))).toBeNull();
  });

  it('rejects empty payloads', () => {
    expect(getBattleInvitationId(message({
      systemPayloadJson: '',
    }))).toBeNull();
  });

  it('rejects malformed JSON', () => {
    expect(getBattleInvitationId(message({
      systemPayloadJson: '{invalid',
    }))).toBeNull();
  });

  it('rejects non-object JSON values', () => {
    for (const value of ['null', 'true', '123', '"text"']) {
      expect(getBattleInvitationId(message({
        systemPayloadJson: value,
      }))).toBeNull();
    }
  });

  it('rejects payloads without invitation identifiers', () => {
    for (const value of ['{}', '[]', '{"id":"test"}']) {
      expect(getBattleInvitationId(message({
        systemPayloadJson: value,
      }))).toBeNull();
    }
  });

  it('rejects non-string identifiers', () => {
    for (const value of [null, 123, true, {}, []]) {
      expect(getBattleInvitationId(message({
        systemPayloadJson: JSON.stringify({
          invitationId: value,
        }),
      }))).toBeNull();
    }
  });

  it('rejects malformed identifiers', () => {
    for (const value of [
      '',
      'invalid',
      '12345678123442348234123456789abc',
      'zzzzzzzz-1234-4234-8234-123456789abc',
      ` ${id}`,
      `${id} `,
    ]) {
      expect(getBattleInvitationId(message({
        systemPayloadJson: JSON.stringify({
          invitationId: value,
        }),
      }))).toBeNull();
    }
  });
});
