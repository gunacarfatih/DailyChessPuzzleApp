import type { Square } from 'chess.js';

export interface BoardMove {
  readonly from: Square;
  readonly to: Square;
}

export function parseBoardMove(
  uci: string | null,
): BoardMove | null {
  if (
    !uci ||
    (uci.length !== 4 && uci.length !== 5) ||
    !/^[a-h][1-8][a-h][1-8][qrbn]?$/.test(uci)
  ) {
    return null;
  }

  const from = uci.slice(0, 2) as Square;
  const to = uci.slice(2, 4) as Square;

  if (from === to) {
    return null;
  }

  return { from, to };
}

export function findKingSquare(
  fen: string,
  color: 'w' | 'b',
): Square | null {
  const placement = fen.split(' ')[0];
  const rows = placement.split('/');

  if (rows.length !== 8) {
    return null;
  }

  const king = color === 'w' ? 'K' : 'k';

  for (let row = 0; row < 8; row++) {
    let column = 0;

    for (const symbol of rows[row]) {
      if (/^[1-8]$/.test(symbol)) {
        column += Number(symbol);
        continue;
      }

      if (symbol === king && column < 8) {
        return `${'abcdefgh'[column]}${8 - row}` as Square;
      }

      column++;
    }
  }

  return null;
}