declare module 'cm-chessboard/src/Chessboard.js' {
  export const COLOR: {
    readonly white: 'w';
    readonly black: 'b';
  };

  export const INPUT_EVENT_TYPE: {
    readonly moveInputStarted: string;
    readonly validateMoveInput: string;
    readonly moveInputCanceled: string;
    readonly moveInputFinished: string;
    readonly movingOverSquare: string;
  };

  export interface MoveInputEvent {
    readonly type: string;
    readonly squareFrom?: string;
    readonly squareTo?: string;
    readonly square?: string;
    readonly piece?: string;
  }

  export interface ChessboardOptions {
    position?: string;
    orientation?: 'w' | 'b';
    responsive?: boolean;
    assetsUrl?: string;
    assetsCache?: boolean;
    extensions?: readonly {
      readonly class: new (...args: never[]) => object;
      readonly props?: Readonly<Record<string, unknown>>;
    }[];
    style?: {
      cssClass?: string;
      showCoordinates?: boolean;
      animationDuration?: number;
      pieces?: {
        file?: string;
        tileSize?: number;
      };
    };
  }

  export class Chessboard {
    constructor(
      context: HTMLElement,
      props?: ChessboardOptions,
    );

    setPosition(
      fen: string,
      animated?: boolean,
    ): Promise<void>;

    getPosition(): string;

    setOrientation(
      color: 'w' | 'b',
      animated?: boolean,
    ): Promise<void>;

    getOrientation(): 'w' | 'b';

    enableMoveInput(
      handler: (event: MoveInputEvent) => boolean,
      color?: 'w' | 'b',
    ): void;

    disableMoveInput(): void;

    destroy(): void;
  }
}