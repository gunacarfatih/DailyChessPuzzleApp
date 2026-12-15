import {
  isBattleQueueStatus,
  isBattleInvitationList,
  isBattleHistoryList,
  isBattleInvitation,
  isBattleProfile,
  isBattleQueueResponse,
  isBattleSessionResponse,
  isNullableBattleSession,
  isNullableBattleQueueTicket,
} from '../models/battle-response-validation';

import { Injectable, inject } from '@angular/core';

import { FeatureApi } from './feature-api';
import { ApiEndpoints } from '../constants/api-endpoints';

import type {
  BattleActionRequest,
  BattleQueueRequest,
  BattleSendInvitationRequest,
  BattleHistoryQuery,
} from '../models/battle';

@Injectable({ providedIn: 'root' })
export class BattleApi {
  private readonly api = inject(FeatureApi);
  private readonly endpoints = ApiEndpoints.battle;

  getActiveMatch() {
    return this.api.get(
      this.endpoints.active,
      isNullableBattleSession,
    );
  }

  getMatch(matchId: string) {
    return this.api.get(
      this.endpoints.match(matchId),
      isBattleSessionResponse,
    );
  }

  ready(matchId: string) {
    return this.api.post(
      this.endpoints.ready(matchId),
      null,
      isBattleSessionResponse,
    );
  }

  applyAction(
    matchId: string,
    request: BattleActionRequest,
  ) {
    return this.api.post(
      this.endpoints.actions(matchId),
      request,
      isBattleSessionResponse,
    );
  }

  joinQueue(request: BattleQueueRequest) {
    return this.api.post(
      this.endpoints.queue,
      request,
      isBattleQueueResponse,
    );
  }

  getQueue() {
    return this.api.get(
      this.endpoints.queue,
      isNullableBattleQueueTicket,
    );
  }

  cancelQueue(ticketId: string) {
    return this.api.delete(
      this.endpoints.cancelQueue(ticketId),
      null,
      isBattleQueueStatus,
    );
  }

  sendInvitation(request: BattleSendInvitationRequest) {
    return this.api.post(
      this.endpoints.invitations,
      request,
      isBattleInvitation,
    );
  }

  getInvitation(invitationId: string) {
    return this.api.get(
      this.endpoints.invitation(invitationId),
      isBattleInvitation,
    );
  }

  getIncomingInvitations() {
    return this.api.get(
      this.endpoints.incomingInvitations,
      isBattleInvitationList,
    );
  }

  getOutgoingInvitations() {
    return this.api.get(
      this.endpoints.outgoingInvitations,
      isBattleInvitationList,
    );
  }

  acceptInvitation(invitationId: string) {
    return this.api.post(
      this.endpoints.acceptInvitation(invitationId),
      null,
      isBattleInvitation,
    );
  }

  rejectInvitation(invitationId: string) {
    return this.api.post(
      this.endpoints.rejectInvitation(invitationId),
      null,
      isBattleInvitation,
    );
  }

  cancelInvitation(invitationId: string) {
    return this.api.post(
      this.endpoints.cancelInvitation(invitationId),
      null,
      isBattleInvitation,
    );
  }

  getProfile() {
    return this.api.get(
      this.endpoints.profile,
      isBattleProfile,
    );
  }

  getHistory(query: BattleHistoryQuery = {}) {
    return this.api.get(
      this.endpoints.history,
      isBattleHistoryList,
      {
        page: query.page ?? 1,
        pageSize: query.pageSize ?? 20,
        type: query.type,
      },
    );
  }
}
