import { InjectionToken } from '@angular/core';

import {
  Chessboard,
  type ChessboardOptions,
} from 'cm-chessboard/src/Chessboard.js';

import {
  Markers,
  type MarkerType,
} from 'cm-chessboard/src/extensions/markers/Markers.js';

import {
  Arrows,
  type ArrowType,
} from 'cm-chessboard/src/extensions/arrows/Arrows.js';

import {
  PromotionDialog,
  type PromotionDialogResult,
} from 'cm-chessboard/src/extensions/promotion-dialog/PromotionDialog.js';

export interface ChessboardRenderer extends Chessboard {
  addMarker(type: MarkerType, square: string): void;

  removeMarkers(
    type?: MarkerType,
    square?: string,
  ): void;

  addLegalMovesMarkers(
    moves: readonly {
      readonly to: string;
      readonly promotion?: string;
    }[],
  ): void;

  removeLegalMovesMarkers(): void;

  addArrow(
    type: ArrowType,
    from: string,
    to: string,
  ): void;

  removeArrows(
    type?: ArrowType,
    from?: string,
    to?: string,
  ): void;

  showPromotionDialog(
    square: string,
    color: 'w' | 'b',
    callback: (result: PromotionDialogResult) => void,
  ): void;

  isPromotionDialogShown(): boolean;
}

export type ChessboardRendererFactory = (
  element: HTMLElement,
  options: ChessboardOptions,
) => ChessboardRenderer;

export const CHESSBOARD_RENDERER =
  new InjectionToken<ChessboardRendererFactory>(
    'CHESSBOARD_RENDERER',
    {
      providedIn: 'root',
      factory: () => (element, options) =>
        new Chessboard(element, {
          ...options,
          extensions: [
            {
              class: Markers,
              props: { autoMarkers: null },
            },
            {
              class: Arrows,
              props: {
                headSize: 7,
                offsetFrom: 0,
                offsetTo: 0.55,
              },
            },
            {
              class: PromotionDialog,
              props: { language: 'en' },
            },
          ],
        }) as ChessboardRenderer,
    },
  );