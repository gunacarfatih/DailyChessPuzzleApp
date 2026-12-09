import {
  findKingSquare,
  parseBoardMove,
} from './board-overlays';

describe('parseBoardMove', () => {
  it('should parse a normal move', () => {
    expect(parseBoardMove('e2e4')).toEqual({
      from: 'e2',
      to: 'e4',
    });
  });

  it('should parse a promotion move', () => {
    expect(parseBoardMove('a7a8q')).toEqual({
      from: 'a7',
      to: 'a8',
    });
  });

  it('should accept underpromotion', () => {
    expect(parseBoardMove('a7a8n')).toEqual({
      from: 'a7',
      to: 'a8',
    });
  });

  it.each([
    null,
    '',
    'e2',
    'e9e4',
    'i2e4',
    'e2e2',
    'a7a8k',
    'E2E4',
    'e2e4\n',
    'e2e4qq',
  ])('should reject invalid move %s', move => {
    expect(parseBoardMove(move)).toBeNull();
  });
});

describe('findKingSquare', () => {
  const fen = '4k3/8/8/8/8/8/8/4K3 w - - 0 1';

  it('should find the white king', () => {
    expect(findKingSquare(fen, 'w')).toBe('e1');
  });

  it('should find the black king', () => {
    expect(findKingSquare(fen, 'b')).toBe('e8');
  });

  it('should find a king on a different rank', () => {
    expect(findKingSquare(
      '8/8/8/3k4/8/8/8/4K3 b - - 0 1',
      'b',
    )).toBe('d5');
  });

  it('should return null for a missing king', () => {
    expect(findKingSquare(
      '8/8/8/8/8/8/8/8',
      'w',
    )).toBeNull();
  });

  it('should reject an incomplete placement', () => {
    expect(findKingSquare('invalid', 'w')).toBeNull();
  });
});