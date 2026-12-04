import 'package:daily_chess_puzzle/core/services/leaderboard_signalr_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signalr_netcore/signalr_client.dart';

class _Hub extends Fake implements HubConnection {
  final calls = <String>[];
  late MethodInvocationFunc event;
  late ReconnectedCallback reconnect;
  @override
  HubConnectionState state = HubConnectionState.Disconnected;
  @override
  Future<void> start() async {
    state = HubConnectionState.Connected;
  }

  @override
  Future<void> stop() async {
    state = HubConnectionState.Disconnected;
  }

  @override
  void on(String name, MethodInvocationFunc callback) {
    event = callback;
  }

  @override
  void onclose(ClosedCallback callback) {}
  @override
  void onreconnected(ReconnectedCallback callback) {
    reconnect = callback;
  }

  @override
  Future<Object?> invoke(String methodName, {List<Object>? args}) async {
    calls.add('$methodName/${args!.single}');
    return null;
  }
}

void main() {
  test(
    'Country switches leave the old group and reconnect joins only once',
    () async {
      final hub = _Hub();
      final service = LeaderboardSignalRService(connectionFactory: () => hub);
      var restored = 0;
      service.onConnectionRestored = () => restored++;
      await service.setCountryCode(' tr ');
      await service.connect();
      await service.refreshSubscriptions();
      await service.setCountryCode('DE');
      hub.reconnect(connectionId: 'next');
      await service.refreshSubscriptions();
      expect(hub.calls, [
        'JoinAllLeaderboards/TR',
        'LeaveAllLeaderboards/TR',
        'JoinAllLeaderboards/DE',
        'JoinAllLeaderboards/DE',
      ]);
      expect(restored, 1);
      await service.disconnect();
      expect(service.isConnected, isFalse);
    },
  );
  test('Invalid events and callbacks from disconnected hubs do not refresh a board', () async {
    final hub = _Hub();
    final service = LeaderboardSignalRService(connectionFactory: () => hub);
    final events = <LeaderboardUpdateEvent>[];
    service.onLeaderboardEvent = events.add;
    await service.connect();
    hub.event([]);
    hub.event(['bad']);
    hub.event([
      {'period': 'year', 'periodKey': '2028'},
    ]);
    hub.event([
      {'period': 'weekly'},
    ]);
    final payload = [
      {'period': ' WEEKLY ', 'periodKey': '2028-01-03', 'countryCode': ' tr '},
    ];
    hub.event(payload);
    await service.disconnect();
    hub.event(payload);
    expect(events.single.period, 'weekly');
    expect(events.single.countryCode, 'TR');
    expect(events.single.globalChanged, isFalse);
  });
}
