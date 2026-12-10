const pieces: Readonly<Record<string, string>> = {
  '♔': 'K',
  '♕': 'Q',
  '♖': 'R',
  '♗': 'B',
  '♘': 'N',
  '♙': 'P',
  '♚': 'k',
  '♛': 'q',
  '♜': 'r',
  '♝': 'b',
  '♞': 'n',
  '♟': 'p',
};

export const PREVIEW_POSITION:
  Readonly<Record<string, string>> = {
    g8: '♚',
    f7: '♟',
    g7: '♟',
    h7: '♟',
    c6: '♞',
    d5: '♟',
    e4: '♙',
    f4: '♕',
    c2: '♙',
    g2: '♙',
    g1: '♔',
    a1: '♖',
  };

export function positionToFen(
  position: Readonly<Record<string, string>>,
): string {
  const rows: string[] = [];

  for (let rank = 8; rank >= 1; rank--) {
    let row = '';
    let empty = 0;

    for (const file of 'abcdefgh') {
      const symbol = position[`${file}${rank}`];
      const piece = pieces[symbol];

      if (!piece) {
        empty++;
        continue;
      }

      if (empty > 0) {
        row += empty;
        empty = 0;
      }

      row += piece;
    }

    if (empty > 0) {
      row += empty;
    }

    rows.push(row);
  }

  return rows.join('/');
}