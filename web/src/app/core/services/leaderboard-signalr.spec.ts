import { TestBed } from '@angular/core/testing';
import { HubConnectionBuilder, HubConnectionState } from '@microsoft/signalr';
import { LeaderboardSignalr } from './leaderboard-signalr';

describe('LeaderboardSignalr', () => {
  let service: LeaderboardSignalr;
  let state: HubConnectionState;

  let handlers: Map<string, (...args: any[]) => void>;
  let reconnecting: () => void;
  let reconnected: () => Promise<void>;
  let closed: () => void;

  const start = vi.fn();
  const stop = vi.fn();
  const invoke = vi.fn();

  beforeEach(() => {
    vi.resetAllMocks();

    state = HubConnectionState.Disconnected;
    handlers = new Map();

    start.mockImplementation(async () => {
      state = HubConnectionState.Connected;
    });

    stop.mockImplementation(async () => {
      state = HubConnectionState.Disconnected;
    });

    invoke.mockResolvedValue(undefined);

    const connection = {
      get state() {
        return state;
      },

      start,
      stop,
      invoke,

      on: (
        name: string,
        handler: (...args: any[]) => void,
      ) => {
        handlers.set(name, handler);
      },

      onreconnecting: (handler: () => void) => {
        reconnecting = handler;
      },

      onreconnected: (handler: () => Promise<void>) => {
        reconnected = handler;
      },

      onclose: (handler: () => void) => {
        closed = handler;
      },
    };

    vi.spyOn(HubConnectionBuilder.prototype, 'build')
      .mockReturnValue(
        connection as unknown as ReturnType<HubConnectionBuilder['build']>,
      );

    TestBed.configureTestingModule({
      providers: [LeaderboardSignalr],
    });

    service = TestBed.inject(LeaderboardSignalr);
  });

  afterEach(async () => {
    await service.disconnect();
    vi.restoreAllMocks();
    vi.useRealTimers();
  });

  it('starts disconnected', () => {
    expect(service.status()).toBe('disconnected');
  });

  it('connects successfully', async () => {
    await service.connect();

    expect(start).toHaveBeenCalledTimes(1);
    expect(service.status()).toBe('connected');
  });

  it('joins global leaderboards', async () => {
    await service.connect();

    expect(invoke).toHaveBeenCalledWith(
      'JoinAllLeaderboards',
      null,
    );
  });

  it('joins the selected country on connection', async () => {
    await service.setCountry('TR');
    await service.connect();

    expect(invoke).toHaveBeenCalledWith(
      'JoinAllLeaderboards',
      'TR',
    );
  });

  it('normalizes country codes', async () => {
    await service.setCountry(' de ');
    await service.connect();

    expect(invoke).toHaveBeenCalledWith(
      'JoinAllLeaderboards',
      'DE',
    );
  });

  it('does not create duplicate connections', async () => {
    await service.connect();
    await service.connect();

    expect(start).toHaveBeenCalledTimes(1);
  });

  it('leaves the old country before joining the new one', async () => {
    await service.setCountry('TR');
    await service.connect();

    invoke.mockClear();

    await service.setCountry('DE');

    expect(invoke).toHaveBeenNthCalledWith(
      1,
      'LeaveAllLeaderboards',
      'TR',
    );

    expect(invoke).toHaveBeenNthCalledWith(
      2,
      'JoinAllLeaderboards',
      'DE',
    );
  });

  it('does not resubscribe to the same country', async () => {
    await service.setCountry('TR');
    await service.connect();

    invoke.mockClear();

    await service.setCountry('TR');

    expect(invoke).not.toHaveBeenCalled();
  });

  it('returns to global rankings', async () => {
    await service.setCountry('TR');
    await service.connect();

    invoke.mockClear();

    await service.setCountry(null);

    expect(invoke).toHaveBeenNthCalledWith(
      1,
      'LeaveAllLeaderboards',
      'TR',
    );

    expect(invoke).toHaveBeenNthCalledWith(
      2,
      'JoinAllLeaderboards',
      null,
    );
  });

  it('restores subscriptions after reconnecting', async () => {
    await service.setCountry('TR');
    await service.connect();

    invoke.mockClear();

    state = HubConnectionState.Reconnecting;
    reconnecting();

    expect(service.status()).toBe('reconnecting');

    state = HubConnectionState.Connected;
    await reconnected();

    expect(invoke).toHaveBeenCalledWith(
      'JoinAllLeaderboards',
      'TR',
    );

    expect(service.status()).toBe('connected');
  });

  it('uses the latest country after reconnecting', async () => {
    await service.setCountry('TR');
    await service.connect();

    state = HubConnectionState.Reconnecting;
    reconnecting();

    await service.setCountry('DE');

    invoke.mockClear();

    state = HubConnectionState.Connected;
    await reconnected();

    expect(invoke).toHaveBeenCalledWith(
      'JoinAllLeaderboards',
      'DE',
    );
  });

  it('emits valid leaderboard updates', async () => {
    const listener = vi.fn();
    const subscription = service.updates$.subscribe(listener);

    await service.connect();

    handlers.get('LeaderboardUpdated')?.({
      period: 'daily',
      periodKey: '2026-12-09',
    });

    expect(listener).toHaveBeenCalledWith({
      period: 'daily',
      periodKey: '2026-12-09',
    });

    subscription.unsubscribe();
  });

  it.each([
    null,
    undefined,
    {},
    { period: 'invalid', periodKey: '2026-12-09' },
    { period: 'daily', periodKey: '' },
    { period: 'daily', periodKey: 123 },
  ])('ignores malformed updates', async payload => {
    const listener = vi.fn();
    const subscription = service.updates$.subscribe(listener);

    await service.connect();

    handlers.get('LeaderboardUpdated')?.(payload);

    expect(listener).not.toHaveBeenCalled();

    subscription.unsubscribe();
  });

  it('emits a notification after connecting', async () => {
    const listener = vi.fn();
    const subscription = service.reconnected$.subscribe(listener);

    await service.connect();

    expect(listener).toHaveBeenCalledTimes(1);

    subscription.unsubscribe();
  });

  it('handles initial connection failure', async () => {
    start.mockRejectedValueOnce(
      new Error('Connection failed'),
    );

    await service.connect();

    expect(service.status()).toBe('error');
  });

  it('retries a failed connection after fifteen seconds', async () => {
    vi.useFakeTimers();

    start.mockRejectedValueOnce(
      new Error('Connection failed'),
    );

    await service.connect();

    expect(start).toHaveBeenCalledTimes(1);

    await vi.advanceTimersByTimeAsync(14999);

    expect(start).toHaveBeenCalledTimes(1);

    await vi.advanceTimersByTimeAsync(1);

    expect(start).toHaveBeenCalledTimes(2);
    expect(service.status()).toBe('connected');
  });

  it('handles subscription failure', async () => {
    invoke.mockRejectedValueOnce(
      new Error('Subscription failed'),
    );

    await service.connect();

    expect(service.status()).toBe('error');
    expect(stop).toHaveBeenCalled();
  });

  it('handles an unexpected connection closure', async () => {
    await service.connect();

    state = HubConnectionState.Disconnected;
    closed();

    expect(service.status()).toBe('disconnected');
  });

  it('disconnects successfully', async () => {
    await service.connect();
    await service.disconnect();

    expect(stop).toHaveBeenCalled();
    expect(service.status()).toBe('disconnected');
  });

  it('ignores updates from an old connection', async () => {
    const listener = vi.fn();
    const subscription = service.updates$.subscribe(listener);

    await service.connect();

    const oldHandler = handlers.get('LeaderboardUpdated');

    await service.disconnect();

    oldHandler?.({
      period: 'daily',
      periodKey: '2026-12-09',
    });

    expect(listener).not.toHaveBeenCalled();

    subscription.unsubscribe();
  });
});