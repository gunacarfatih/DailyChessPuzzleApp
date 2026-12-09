import { Chess } from 'chess.js';
import { buildWatchPositions } from './watch-positions';

import {
  WATCH_START_FEN,
} from '../../../core/testing/profile-fixture';

describe('buildWatchPositions', () => {
  it('preserves the initial position', () => {
    const result = buildWatchPositions(
      WATCH_START_FEN,
      'e2e4',
    );

    expect(result.positions[0]).toBe(WATCH_START_FEN);
  });

  it('creates a position for every move', () => {
    const result = buildWatchPositions(
      WATCH_START_FEN,
      'e2e4 e7e5 g1f3 b8c6',
    );

    expect(result.moves).toHaveLength(4);
    expect(result.positions).toHaveLength(5);
  });

  it('converts UCI moves to SAN', () => {
    const result = buildWatchPositions(
      WATCH_START_FEN,
      'e2e4 e7e5 g1f3 b8c6',
    );

    expect(result.moves.map(move => move.san)).toEqual([
      'e4', 'e5', 'Nf3', 'Nc6',
    ]);
  });

  it('handles extra whitespace', () => {
    const result = buildWatchPositions(
      WATCH_START_FEN,
      '  e2e4   e7e5  ',
    );

    expect(result.moves).toHaveLength(2);
  });

  it('sets solver side opposite the first mover', () => {
    expect(buildWatchPositions(
      WATCH_START_FEN,
      'e2e4',
    ).solverSide).toBe('b');
  });

  it('rejects invalid FEN', () => {
    expect(() =>
      buildWatchPositions('invalid', 'e2e4'),
    ).toThrow();
  });

  it('rejects empty FEN', () => {
    expect(() =>
      buildWatchPositions('', 'e2e4'),
    ).toThrow();
  });

  it('rejects empty moves', () => {
    expect(() =>
      buildWatchPositions(WATCH_START_FEN, ' '),
    ).toThrow();
  });

  it('rejects invalid UCI syntax', () => {
    expect(() =>
      buildWatchPositions(WATCH_START_FEN, 'invalid'),
    ).toThrow();
  });

  it('rejects illegal chess moves', () => {
    expect(() =>
      buildWatchPositions(WATCH_START_FEN, 'e2e5'),
    ).toThrow();
  });

  it('rejects illegal later moves', () => {
    expect(() =>
      buildWatchPositions(
        WATCH_START_FEN,
        'e2e4 e7e5 e4e7',
      ),
    ).toThrow();
  });

  it('supports castling', () => {
    const result = buildWatchPositions(
      'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1',
      'e1g1',
    );

    expect(result.moves[0].san).toBe('O-O');

    const chess = new Chess(result.positions[1]);

    expect(chess.get('g1')?.type).toBe('k');
    expect(chess.get('f1')?.type).toBe('r');
  });

  it('supports en passant', () => {
    const result = buildWatchPositions(
      WATCH_START_FEN,
      'e2e4 a7a6 e4e5 d7d5 e5d6',
    );

    const chess = new Chess(result.positions[5]);

    expect(chess.get('d6')?.type).toBe('p');
    expect(chess.get('d5')).toBeUndefined();
  });

  it('supports queen promotion', () => {
    const result = buildWatchPositions(
      '7k/P7/8/8/8/8/8/7K w - - 0 1',
      'a7a8q',
    );

    const chess = new Chess(result.positions[1]);

    expect(chess.get('a8')?.type).toBe('q');
  });

  it('supports underpromotion', () => {
    const result = buildWatchPositions(
      '7k/P7/8/8/8/8/8/7K w - - 0 1',
      'a7a8n',
    );

    const chess = new Chess(result.positions[1]);

    expect(chess.get('a8')?.type).toBe('n');
  });

  it('preserves checkmate notation', () => {
    const result = buildWatchPositions(
      WATCH_START_FEN,
      'f2f3 e7e5 g2g4 d8h4',
    );

    expect(result.moves[3].san).toBe('Qh4#');
  });

  it('returns immutable positions and moves', () => {
    const result = buildWatchPositions(
      WATCH_START_FEN,
      'e2e4',
    );

    expect(Object.isFrozen(result)).toBe(true);
    expect(Object.isFrozen(result.positions)).toBe(true);
    expect(Object.isFrozen(result.moves)).toBe(true);
    expect(Object.isFrozen(result.moves[0])).toBe(true);
  });
});