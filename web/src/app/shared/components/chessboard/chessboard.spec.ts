import { getTranslocoTestingModule } from '../../../core/i18n/transloco-testing';
import { MARKER_TYPE } from 'cm-chessboard/src/extensions/markers/Markers.js';
import { ARROW_TYPE } from 'cm-chessboard/src/extensions/arrows/Arrows.js';
import { CHESSBOARD_RENDERER } from './chessboard-renderer';
import { TestBed } from '@angular/core/testing';
import { DEFAULT_POSITION } from 'chess.js';
import { Chessboard } from './chessboard';

const mocks = vi.hoisted(() => ({
  create: vi.fn(),
  setPosition: vi.fn().mockResolvedValue(undefined),
  setOrientation: vi.fn().mockResolvedValue(undefined),
  enableMoveInput: vi.fn(),
  disableMoveInput: vi.fn(),
  destroy: vi.fn(),
  addMarker: vi.fn(),
  removeMarkers: vi.fn(),
  addLegalMovesMarkers: vi.fn(),
  removeLegalMovesMarkers: vi.fn(),
  addArrow: vi.fn(),
  removeArrows: vi.fn(),
  showPromotionDialog: vi.fn(),
  isPromotionDialogShown: vi.fn().mockReturnValue(false),
}));

describe('Chessboard', () => {
  beforeEach(async () => {
    vi.clearAllMocks();

    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Chessboard],
      providers: [
        {
          provide: CHESSBOARD_RENDERER,
          useValue: (
            element: HTMLElement,
            options: unknown,
          ) => {
            mocks.create(element, options);

            return {
              setPosition: mocks.setPosition,
              setOrientation: mocks.setOrientation,
              enableMoveInput: mocks.enableMoveInput,
              disableMoveInput: mocks.disableMoveInput,
              destroy: mocks.destroy,
              addMarker: mocks.addMarker,
              removeMarkers: mocks.removeMarkers,
              addLegalMovesMarkers: mocks.addLegalMovesMarkers,
              removeLegalMovesMarkers: mocks.removeLegalMovesMarkers,
              addArrow: mocks.addArrow,
              removeArrows: mocks.removeArrows,
              showPromotionDialog: mocks.showPromotionDialog,
              isPromotionDialogShown: mocks.isPromotionDialogShown,
            };
          },
        },
      ],
    }).compileComponents();
  });

  it('commits player and opponent positions once without restoring the old FEN', async () => {
    const fixture = TestBed.createComponent(Chessboard);
    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.detectChanges();
    await fixture.whenStable();
    const player = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1';
    const reply = 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2';
    await fixture.componentInstance.animatePositions([player, reply], () => true,
      () => fixture.componentRef.setInput('fen', reply));
    fixture.detectChanges();
    await fixture.whenStable();
    expect(mocks.setPosition.mock.calls.map(call => call[0])).toEqual([player, reply]);
  });

  it('expires transient marks but keeps a solved practice mark until the next puzzle', () => {
    vi.useFakeTimers();
    try {
      const fixture = TestBed.createComponent(Chessboard);
      for (const result of ['wrong', 'correct', 'solved']) {
        fixture.componentRef.setInput('result', result);
        fixture.detectChanges();
        expect(fixture.componentInstance.mark()).toBe(result !== 'wrong');
        vi.advanceTimersByTime(350);
        expect(fixture.componentInstance.mark()).toBe(result === 'solved' ? true : null);
      }
      fixture.componentRef.setInput('result', null);
      fixture.detectChanges();
      expect(fixture.componentInstance.mark()).toBeNull();
    } finally { vi.useRealTimers(); }
  });

  it('should create the component', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    expect(fixture.componentInstance).toBeTruthy();
  });

  it('shows the turn indicator only when enabled and reflects the FEN turn', async () => {
    const fixture = TestBed.createComponent(Chessboard);
    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.detectChanges();
    expect(fixture.nativeElement.querySelector('.board-turn-indicator')).toBeNull();
    fixture.componentRef.setInput('showTurnIndicator', true);
    fixture.detectChanges();
    expect(fixture.nativeElement.querySelector('.board-turn-dot.black')).toBeNull();
    expect(fixture.nativeElement.querySelector('.board-turn-dot')).not.toBeNull();
    fixture.componentRef.setInput('fen', DEFAULT_POSITION.replace(' w ', ' b '));
    fixture.detectChanges();
    await fixture.whenStable();
    expect(fixture.nativeElement.querySelector('.board-turn-dot.black')).not.toBeNull();
  });

  it('should initialize the SVG renderer', async () => {
    const fixture = TestBed.createComponent(Chessboard);
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.create).toHaveBeenCalledTimes(1);
  });

  it('should remain read-only by default', async () => {
    const fixture = TestBed.createComponent(Chessboard);
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.enableMoveInput).not.toHaveBeenCalled();
  });

  it('should preserve the position input', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('position', {
      e1: '♔',
      e8: '♚',
    });

    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.create).toHaveBeenCalledWith(
      expect.anything(),
      expect.objectContaining({
        position: '4k3/8/8/8/8/8/8/4K3',
      }),
    );
  });

  it('should accept FEN input', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.create).toHaveBeenCalledWith(
      expect.anything(),
      expect.objectContaining({
        position: DEFAULT_POSITION,
      }),
    );
  });

  it('should initialize flipped orientation', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('flipped', true);
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.create).toHaveBeenCalledWith(
      expect.anything(),
      expect.objectContaining({
        orientation: 'b',
      }),
    );
  });

  it('should enable interactive input with valid FEN', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.componentRef.setInput('interactive', true);
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.enableMoveInput).toHaveBeenCalledTimes(1);
  });

  it('should reject interaction with invalid FEN', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('fen', 'invalid');
    fixture.componentRef.setInput('interactive', true);
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.enableMoveInput).not.toHaveBeenCalled();

    expect(
      fixture.nativeElement.querySelector('[role="alert"]'),
    ).not.toBeNull();
  });

  it('should respect disabled input', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.componentRef.setInput('interactive', true);
    fixture.componentRef.setInput('disabled', true);
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.enableMoveInput).not.toHaveBeenCalled();
  });

  it('should emit a legal move without committing it', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.componentRef.setInput('interactive', true);
    fixture.detectChanges();
    await fixture.whenStable();

    const emit = vi.fn();

    fixture.componentInstance.moveRequested.subscribe(emit);

    const handler = mocks.enableMoveInput.mock.calls[0][0];

    expect(handler({
      type: 'validateMoveInput',
      squareFrom: 'e2',
      squareTo: 'e4',
    })).toBe(false);

    expect(emit).toHaveBeenCalledWith('e2e4');
  });

  it('should not emit an illegal move', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.componentRef.setInput('interactive', true);
    fixture.detectChanges();
    await fixture.whenStable();

    const emit = vi.fn();

    fixture.componentInstance.moveRequested.subscribe(emit);

    const handler = mocks.enableMoveInput.mock.calls[0][0];

    expect(handler({
      type: 'validateMoveInput',
      squareFrom: 'e2',
      squareTo: 'e5',
    })).toBe(false);

    expect(emit).not.toHaveBeenCalled();
  });

  it('should destroy the SVG renderer', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.detectChanges();
    await fixture.whenStable();
    fixture.destroy();

    expect(mocks.destroy).toHaveBeenCalledTimes(1);
  });

  it('should highlight the last move', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('lastMove', 'e2e4');
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.addMarker).toHaveBeenCalledWith(
      MARKER_TYPE.square, 'e2',
    );

    expect(mocks.addMarker).toHaveBeenCalledWith(
      MARKER_TYPE.square, 'e4',
    );
  });

  it('should display a hint arrow', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('hintMove', 'e2e4');
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.addArrow).toHaveBeenCalledWith(
      ARROW_TYPE.warning, 'e2', 'e4',
    );
  });

  it('should not draw an invalid hint', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('hintMove', 'invalid');
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.addArrow).not.toHaveBeenCalled();
  });

  it('should highlight a checked king', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput(
      'fen',
      '4k3/8/8/8/8/8/4r3/4K3 w - - 0 1',
    );

    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.addMarker).toHaveBeenCalledWith(
      MARKER_TYPE.frameDanger, 'e1',
    );
  });

  it('should respect the showCheck option', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput(
      'fen',
      '4k3/8/8/8/8/8/4r3/4K3 w - - 0 1',
    );

    fixture.componentRef.setInput('showCheck', false);
    fixture.detectChanges();
    await fixture.whenStable();

    expect(mocks.addMarker).not.toHaveBeenCalledWith(
      MARKER_TYPE.frameDanger, 'e1',
    );
  });

  it('should display legal moves on selection', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.componentRef.setInput('interactive', true);
    fixture.detectChanges();
    await fixture.whenStable();

    const handler = mocks.enableMoveInput.mock.calls[0][0];

    expect(handler({
      type: 'moveInputStarted',
      squareFrom: 'e2',
    })).toBe(true);

    expect(mocks.addMarker).toHaveBeenCalledWith(
      MARKER_TYPE.framePrimary, 'e2',
    );

    expect(mocks.addLegalMovesMarkers).toHaveBeenCalledWith(
      expect.arrayContaining([
        expect.objectContaining({ to: 'e3' }),
        expect.objectContaining({ to: 'e4' }),
      ]),
    );
  });

  it('should not show legal markers when disabled', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.componentRef.setInput('interactive', true);
    fixture.componentRef.setInput('showLegalMoves', false);

    fixture.detectChanges();
    await fixture.whenStable();

    const handler = mocks.enableMoveInput.mock.calls[0][0];

    handler({
      type: 'moveInputStarted',
      squareFrom: 'e2',
    });

    expect(mocks.addLegalMovesMarkers).not.toHaveBeenCalled();
  });

  it('should clear selection when a move is canceled', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.componentRef.setInput('interactive', true);
    fixture.detectChanges();
    await fixture.whenStable();

    const handler = mocks.enableMoveInput.mock.calls[0][0];

    mocks.removeLegalMovesMarkers.mockClear();

    handler({ type: 'moveInputCanceled' });

    expect(mocks.removeLegalMovesMarkers)
      .toHaveBeenCalledTimes(1);
  });

  it('should request the native promotion dialog', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput(
      'fen',
      '4k3/P7/8/8/8/8/8/4K3 w - - 0 1',
    );

    fixture.componentRef.setInput('interactive', true);
    fixture.detectChanges();
    await fixture.whenStable();

    const handler = mocks.enableMoveInput.mock.calls[0][0];

    expect(handler({
      type: 'validateMoveInput',
      squareFrom: 'a7',
      squareTo: 'a8',
    })).toBe(false);

    expect(mocks.showPromotionDialog).toHaveBeenCalledWith(
      'a8', 'w', expect.any(Function),
    );
  });

  it('should emit the selected promotion move', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput(
      'fen',
      '4k3/P7/8/8/8/8/8/4K3 w - - 0 1',
    );

    fixture.componentRef.setInput('interactive', true);
    fixture.detectChanges();
    await fixture.whenStable();

    const emit = vi.fn();
    fixture.componentInstance.moveRequested.subscribe(emit);

    const handler = mocks.enableMoveInput.mock.calls[0][0];

    handler({
      type: 'validateMoveInput',
      squareFrom: 'a7',
      squareTo: 'a8',
    });

    const callback =
      mocks.showPromotionDialog.mock.calls[0][2];

    callback({
      type: 'pieceSelected',
      square: 'a8',
      piece: 'wn',
    });

    expect(emit).toHaveBeenCalledWith('a7a8n');
  });

  it('should not emit a canceled promotion', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput(
      'fen',
      '4k3/P7/8/8/8/8/8/4K3 w - - 0 1',
    );

    fixture.componentRef.setInput('interactive', true);
    fixture.detectChanges();
    await fixture.whenStable();

    const emit = vi.fn();
    fixture.componentInstance.moveRequested.subscribe(emit);

    const handler = mocks.enableMoveInput.mock.calls[0][0];

    handler({
      type: 'validateMoveInput',
      squareFrom: 'a7',
      squareTo: 'a8',
    });

    const callback =
      mocks.showPromotionDialog.mock.calls[0][2];

    callback({ type: 'canceled' });

    expect(emit).not.toHaveBeenCalled();
  });

  it('should emit a board touch during interaction', async () => {
    const fixture = TestBed.createComponent(Chessboard);

    fixture.componentRef.setInput('fen', DEFAULT_POSITION);
    fixture.componentRef.setInput('interactive', true);
    fixture.detectChanges();
    await fixture.whenStable();

    const emit = vi.fn();
    fixture.componentInstance.boardTouched.subscribe(emit);

    fixture.nativeElement
      .querySelector('.board-container')
      .dispatchEvent(new Event('pointerdown'));

    expect(emit).toHaveBeenCalledTimes(1);
  });
});