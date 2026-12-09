import type { Provider } from '@angular/core';

import {
  CHESSBOARD_RENDERER,
  type ChessboardRenderer,
  type ChessboardRendererFactory,
} from '../../shared/components/chessboard/chessboard-renderer';

export function provideMockChessboardRenderer(): Provider {
  const factory: ChessboardRendererFactory = (
    _element,
    options,
  ) => {
    let position = options.position ?? '';
    let orientation = options.orientation ?? 'w';

    const renderer: ChessboardRenderer = {
      async setPosition(fen: string): Promise<void> {
        position = fen;
      },

      getPosition(): string {
        return position;
      },

      async setOrientation(color: 'w' | 'b'): Promise<void> {
        orientation = color;
      },

      getOrientation(): 'w' | 'b' {
        return orientation;
      },

      enableMoveInput() {},
      disableMoveInput() {},
      destroy() {},

      addMarker() {},
      removeMarkers() {},

      addLegalMovesMarkers() {},
      removeLegalMovesMarkers() {},

      addArrow() {},
      removeArrows() {},

      showPromotionDialog() {},

      isPromotionDialogShown(): boolean {
        return false;
      },
    };

    return renderer;
  };

  return {
    provide: CHESSBOARD_RENDERER,
    useValue: factory,
  };
}