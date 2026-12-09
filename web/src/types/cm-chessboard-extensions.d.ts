declare module 'cm-chessboard/src/extensions/markers/Markers.js' {
  export interface MarkerType {
    readonly class: string;
    readonly slice: string;
    readonly position?: string;
  }

  export const MARKER_TYPE: {
    readonly frame: MarkerType;
    readonly framePrimary: MarkerType;
    readonly frameDanger: MarkerType;
    readonly circle: MarkerType;
    readonly circlePrimary: MarkerType;
    readonly circleDanger: MarkerType;
    readonly circleDangerFilled: MarkerType;
    readonly square: MarkerType;
    readonly dot: MarkerType;
    readonly bevel: MarkerType;
  };

  export class Markers {}
}

declare module 'cm-chessboard/src/extensions/arrows/Arrows.js' {
  export interface ArrowType {
    readonly class: string;
  }

  export const ARROW_TYPE: {
    readonly default: ArrowType;
    readonly success: ArrowType;
    readonly secondary: ArrowType;
    readonly warning: ArrowType;
    readonly info: ArrowType;
    readonly danger: ArrowType;
  };

  export class Arrows {}
}

declare module 'cm-chessboard/src/extensions/promotion-dialog/PromotionDialog.js' {
  export const PROMOTION_DIALOG_RESULT_TYPE: {
    readonly pieceSelected: 'pieceSelected';
    readonly canceled: 'canceled';
  };

  export type PromotionDialogResult =
    | {
        readonly type: 'pieceSelected';
        readonly square: string;
        readonly piece: string;
      }
    | {
        readonly type: 'canceled';
      };

  export class PromotionDialog {}
}