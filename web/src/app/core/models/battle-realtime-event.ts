import {
  isGuid,
  isRecord,
  isNonNegativeInteger,
} from './feature-validation';

import {
  BattleMatchStatus,
} from './battle';

import type {
  BattleChangedDto,
} from './battle';

export function isBattleRealtimeEvent(
  value: unknown,
): value is BattleChangedDto {
  if (!isRecord(value)) {
    return false;
  }

  const status = value['status'];

  return (
    isGuid(value['matchId'])
    && isNonNegativeInteger(value['version'])
    && (
      status === BattleMatchStatus.Waiting
      || status === BattleMatchStatus.Active
      || status === BattleMatchStatus.Completed
      || status === BattleMatchStatus.Cancelled
    )
  );
}
