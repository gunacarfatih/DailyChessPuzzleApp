import { DEFAULT_POSITION } from 'chess.js';
import { ChessEngine } from './chess-engine';

describe('ChessEngine', () => {
  let engine: ChessEngine;

  beforeEach(() => {
    engine = new ChessEngine();
  });

  it('should initialize the starting position', () => {
    expect(engine.fen).toBe(DEFAULT_POSITION);
    expect(engine.turn).toBe('w');
  });

  it('should validate the starting FEN', () => {
    expect(ChessEngine.isValidFen(DEFAULT_POSITION)).toBe(true);
  });

  it('should reject invalid FEN', () => {
    expect(ChessEngine.isValidFen('invalid')).toBe(false);
  });

  it('should preserve position when loading invalid FEN', () => {
    expect(engine.load('invalid')).toBe(false);
    expect(engine.fen).toBe(DEFAULT_POSITION);
  });

  it('should load a valid FEN', () => {
    const fen = '4k3/8/8/8/8/8/8/4K3 b - - 0 1';

    expect(engine.load(fen)).toBe(true);
    expect(engine.fen).toBe(fen);
    expect(engine.turn).toBe('b');
  });

  it('should return 20 initial legal moves', () => {
    expect(engine.getLegalMoves()).toHaveLength(20);
  });

  it('should return legal pawn destinations', () => {
    expect(engine.getLegalDestinations('e2')).toEqual(
      expect.arrayContaining(['e3', 'e4'])
    );

    expect(engine.getLegalDestinations('e2')).toHaveLength(2);
  });

  it('should return no moves for an empty square', () => {
    expect(engine.getLegalMoves('e4')).toHaveLength(0);
  });

  it('should return no moves for the opposing side', () => {
    expect(engine.getLegalMoves('e7')).toHaveLength(0);
  });

  it('should validate a legal UCI move', () => {
    expect(engine.isLegalMove('e2e4')).toBe(true);
  });

  it('should reject an illegal move', () => {
    expect(engine.isLegalMove('e2e5')).toBe(false);
  });

  it.each([
    '',
    'e2',
    'E2E4',
    'i2e4',
    'e2e9',
    'e2e4k',
    'e2e4 ',
    'e2e4\n',
  ])('should reject malformed UCI: %s', uci => {
    expect(engine.isLegalMove(uci)).toBe(false);
    expect(engine.play(uci)).toBeNull();
  });

  it('should execute a legal move', () => {
    const move = engine.play('e2e4');

    expect(move?.uci).toBe('e2e4');
    expect(move?.san).toBe('e4');
    expect(engine.turn).toBe('b');
  });

  it('should preserve position after an illegal move', () => {
    const before = engine.fen;

    expect(engine.play('e2e5')).toBeNull();
    expect(engine.fen).toBe(before);
  });

  it('should preview a move without changing position', () => {
    const before = engine.fen;
    const preview = engine.preview('e2e4');

    expect(preview).not.toBeNull();
    expect(preview).not.toBe(before);
    expect(engine.fen).toBe(before);
    expect(engine.getHistory()).toHaveLength(0);
  });

  it('should reject an illegal preview', () => {
    expect(engine.preview('e2e5')).toBeNull();
  });

  it('should enforce alternating turns', () => {
    engine.play('e2e4');

    expect(engine.play('d2d4')).toBeNull();
    expect(engine.play('e7e5')).not.toBeNull();
  });

  it('should undo the last move', () => {
    engine.play('e2e4');

    expect(engine.undo()?.uci).toBe('e2e4');
    expect(engine.fen).toBe(DEFAULT_POSITION);
  });

  it('should return null when there is nothing to undo', () => {
    expect(engine.undo()).toBeNull();
  });

  it('should maintain move history', () => {
    engine.play('e2e4');
    engine.play('e7e5');

    expect(engine.getHistory().map(move => move.uci))
      .toEqual(['e2e4', 'e7e5']);
  });

  it('should reset position and history', () => {
    engine.play('e2e4');
    engine.reset();

    expect(engine.fen).toBe(DEFAULT_POSITION);
    expect(engine.getHistory()).toHaveLength(0);
  });

  it('should support kingside castling', () => {
    engine.load('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');

    expect(engine.play('e1g1')?.san).toBe('O-O');
    expect(engine.fen.split(' ')[0]).toBe(
      'r3k2r/8/8/8/8/8/8/R4RK1'
    );
  });

  it('should support queenside castling', () => {
    engine.load('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');

    expect(engine.play('e1c1')?.san).toBe('O-O-O');
  });

  it('should support en passant', () => {
    engine.load('4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1');

    expect(engine.play('e5d6')).not.toBeNull();
    expect(engine.fen.split(' ')[0]).toBe(
      '4k3/8/3P4/8/8/8/8/4K3'
    );
  });

  it('should detect required promotion', () => {
    engine.load('4k3/P7/8/8/8/8/8/4K3 w - - 0 1');

    expect(engine.requiresPromotion('a7', 'a8')).toBe(true);
  });

  it('should require an explicit promotion piece', () => {
    engine.load('4k3/P7/8/8/8/8/8/4K3 w - - 0 1');

    expect(engine.play('a7a8')).toBeNull();
  });

  it.each(['q', 'r', 'b', 'n'])(
    'should support promotion to %s',
    piece => {
      engine.load('4k3/P7/8/8/8/8/8/4K3 w - - 0 1');

      expect(engine.play(`a7a8${piece}`)?.promotion)
        .toBe(piece);
    }
  );

  it('should deduplicate promotion destinations', () => {
    engine.load('4k3/P7/8/8/8/8/8/4K3 w - - 0 1');

    expect(engine.getLegalDestinations('a7')).toEqual(['a8']);
  });

  it('should detect check', () => {
    engine.load('4k3/8/8/8/8/8/4R3/4K3 b - - 0 1');

    expect(engine.status.isCheck).toBe(true);
  });

  it('should detect checkmate', () => {
    engine.play('f2f3');
    engine.play('e7e5');
    engine.play('g2g4');
    engine.play('d8h4');

    expect(engine.status.isCheckmate).toBe(true);
    expect(engine.status.isGameOver).toBe(true);
    expect(engine.getLegalMoves()).toHaveLength(0);
  });

  it('should detect stalemate', () => {
    engine.load('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1');

    expect(engine.status.isStalemate).toBe(true);
    expect(engine.status.isDraw).toBe(true);
    expect(engine.status.isGameOver).toBe(true);
  });

  it('should detect insufficient material', () => {
    engine.load('4k3/8/8/8/8/8/8/4K3 w - - 0 1');

    expect(engine.status.isDraw).toBe(true);
  });

  it('should prevent a pinned piece from exposing its king', () => {
    engine.load('k3r3/8/8/8/8/8/4R3/4K3 w - - 0 1');

    expect(engine.isLegalMove('e2d2')).toBe(false);
  });

  it('should isolate independent game instances', () => {
    const second = new ChessEngine();

    engine.play('e2e4');

    expect(second.fen).toBe(DEFAULT_POSITION);
  });
});