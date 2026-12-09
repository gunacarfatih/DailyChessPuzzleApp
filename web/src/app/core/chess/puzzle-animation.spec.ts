import { DEFAULT_POSITION } from 'chess.js';

import { ChessEngine } from './chess-engine';

import {
  buildMoveAnimation,
  buildRejectedMoveAnimation,
} from './puzzle-animation';

describe('Puzzle animation', () => {
  it('should build one frame for one move', () => {
    const frames = buildMoveAnimation(
      DEFAULT_POSITION,
      ['e2e4'],
    );

    expect(frames).toHaveLength(1);
    expect(frames[0]).not.toBe(DEFAULT_POSITION);
  });

  it('should animate player and opponent separately', () => {
    const frames = buildMoveAnimation(
      DEFAULT_POSITION,
      ['e2e4', 'e7e5'],
    );

    expect(frames).toHaveLength(2);
    expect(frames[0]).not.toBe(frames[1]);
  });

  it('should preserve the final chess position', () => {
    const engine = new ChessEngine(DEFAULT_POSITION);

    engine.play('e2e4');
    engine.play('e7e5');

    const frames = buildMoveAnimation(
      DEFAULT_POSITION,
      ['e2e4', 'e7e5'],
    );

    expect(frames[1]).toBe(engine.fen);
  });

  it('should return to the original position after rejection', () => {
    const frames = buildRejectedMoveAnimation(
      DEFAULT_POSITION,
      'e2e4',
    );

    expect(frames).toHaveLength(2);
    expect(frames[0]).not.toBe(DEFAULT_POSITION);
    expect(frames[1]).toBe(DEFAULT_POSITION);
  });

  it('should reject an illegal move', () => {
    expect(
      buildMoveAnimation(DEFAULT_POSITION, ['e2e5']),
    ).toEqual([]);
  });

  it('should reject a partially invalid sequence', () => {
    expect(
      buildMoveAnimation(
        DEFAULT_POSITION,
        ['e2e4', 'e7e4'],
      ),
    ).toEqual([]);
  });

  it('should reject an invalid FEN', () => {
    expect(
      buildMoveAnimation('invalid', ['e2e4']),
    ).toEqual([]);
  });

  it('should handle an empty sequence', () => {
    expect(
      buildMoveAnimation(DEFAULT_POSITION, []),
    ).toEqual([]);
  });

  it('should reject an illegal rejected-move preview', () => {
    expect(
      buildRejectedMoveAnimation(
        DEFAULT_POSITION,
        'e2e5',
      ),
    ).toEqual([]);
  });

  it('should support promotion moves', () => {
    const frames = buildMoveAnimation(
      '4k3/P7/8/8/8/8/8/4K3 w - - 0 1',
      ['a7a8q'],
    );

    expect(frames).toHaveLength(1);
    expect(frames[0].startsWith('Q')).toBe(true);
  });
});