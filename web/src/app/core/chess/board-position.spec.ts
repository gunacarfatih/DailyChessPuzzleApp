import {
  positionToFen,
  PREVIEW_POSITION,
} from './board-position';

describe('positionToFen', () => {
  it('should convert an empty board', () => {
    expect(positionToFen({}))
      .toBe('8/8/8/8/8/8/8/8');
  });

  it('should convert both kings', () => {
    expect(positionToFen({
      e1: '♔',
      e8: '♚',
    })).toBe('4k3/8/8/8/8/8/8/4K3');
  });

  it('should preserve the existing preview', () => {
    expect(positionToFen(PREVIEW_POSITION))
      .toBe('6k1/5ppp/2n5/3p4/4PQ2/8/2P3P1/R5K1');
  });

  it('should convert all white pieces', () => {
    expect(positionToFen({
      a1: '♖',
      b1: '♘',
      c1: '♗',
      d1: '♕',
      e1: '♔',
      f1: '♗',
      g1: '♘',
      h1: '♖',
    })).toBe('8/8/8/8/8/8/8/RNBQKBNR');
  });

  it('should ignore unsupported symbols', () => {
    expect(positionToFen({
      e4: 'x',
    })).toBe('8/8/8/8/8/8/8/8');
  });
});