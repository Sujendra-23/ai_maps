import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_maps/models/stop.dart';
import 'package:ai_maps/models/route_plan.dart';
import 'package:ai_maps/providers/route_provider.dart';
import 'package:ai_maps/services/claude_service.dart';

// ─── Stub ────────────────────────────────────────────────────────────────────

class _FakeClaudeService extends ClaudeService {
  RoutePlan? result;
  Exception? error;

  @override
  Future<RoutePlan> planRoute(
    String _,
    {
      double? lat,
      double? lng,
      List<Map<String, String>> history = const [],
      RoutePlan? currentRoute,
      String preferencesContext = '',
    }
  ) async {
    if (error != null) throw error!;
    return result!;
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

Map<String, dynamic> _stopJson({
  String name = 'Test Stop',
  String type = 'start',
  String description = 'A test stop',
  String? detour,
  double lat = 36.7,
  double lng = -119.4,
}) =>
    {
      'name': name,
      'type': type,
      'description': description,
      if (detour != null) 'detour': detour,
      'lat': lat,
      'lng': lng,
    };

Map<String, dynamic> _routeJson({List<Map<String, dynamic>>? stops}) => {
      'origin': 'Los Angeles, CA',
      'destination': 'San Francisco, CA',
      'total_distance': '380 miles',
      'total_time': '6 hr 0 min',
      'summary': 'Scenic drive up the California coast.',
      'stops': stops ??
          [
            _stopJson(type: 'start', lat: 34.05, lng: -118.24),
            _stopJson(name: 'Midpoint', type: 'food', lat: 35.0, lng: -119.0),
            _stopJson(name: 'End', type: 'end', lat: 37.77, lng: -122.42),
          ],
    };

// ─── Tests ────────────────────────────────────────────────────────────────────

void main() {
  // ── Stop model ──────────────────────────────────────────────────────────────
  group('Stop.fromJson', () {
    test('parses all fields correctly', () {
      final stop = Stop.fromJson(
        _stopJson(
            name: 'Bakersfield',
            type: 'fuel',
            description: 'Gas up here',
            detour: '5 min detour',
            lat: 35.37,
            lng: -119.01),
      );
      expect(stop.name, 'Bakersfield');
      expect(stop.type, StopType.fuel);
      expect(stop.description, 'Gas up here');
      expect(stop.detour, '5 min detour');
      expect(stop.lat, closeTo(35.37, 0.001));
      expect(stop.lng, closeTo(-119.01, 0.001));
    });

    test('defaults unknown type to end', () {
      final stop = Stop.fromJson(_stopJson(type: 'unknown_xyz'));
      expect(stop.type, StopType.end);
    });

    test('parses integer lat/lng as double', () {
      final stop = Stop.fromJson({
        'name': 'X',
        'type': 'rest',
        'description': 'y',
        'lat': 36,
        'lng': -120
      });
      expect(stop.lat, isA<double>());
      expect(stop.lng, isA<double>());
    });

    for (final entry in {
      'start': StopType.start,
      'food': StopType.food,
      'fuel': StopType.fuel,
      'attraction': StopType.attraction,
      'rest': StopType.rest,
      'end': StopType.end,
    }.entries) {
      test('parses type "${entry.key}"', () {
        expect(Stop.fromJson(_stopJson(type: entry.key)).type, entry.value);
      });
    }
  });

  group('Stop computed properties', () {
    test('label matches type string', () {
      for (final type in StopType.values) {
        final stop = Stop.fromJson(
            _stopJson(type: type.name == 'end' ? 'end' : type.name));
        expect(stop.label, type.name);
      }
    });

    test('every type has a non-null color and icon', () {
      for (final type in StopType.values) {
        final stop = Stop.fromJson(
            _stopJson(type: type.name == 'end' ? 'end' : type.name));
        // just accessing them shouldn't throw
        expect(stop.color, isNotNull);
        expect(stop.icon, isNotNull);
      }
    });
  });

  // ── RoutePlan model ─────────────────────────────────────────────────────────
  group('RoutePlan.fromJson', () {
    test('parses top-level fields', () {
      final plan = RoutePlan.fromJson(_routeJson());
      expect(plan.origin, 'Los Angeles, CA');
      expect(plan.destination, 'San Francisco, CA');
      expect(plan.totalDistance, '380 miles');
      expect(plan.totalTime, '6 hr 0 min');
      expect(plan.summary, 'Scenic drive up the California coast.');
    });

    test('parses stops list', () {
      final plan = RoutePlan.fromJson(_routeJson());
      expect(plan.stops, hasLength(3));
      expect(plan.stops.first.type, StopType.start);
      expect(plan.stops.last.type, StopType.end);
    });

    test('empty stops list is valid', () {
      final plan = RoutePlan.fromJson(_routeJson(stops: []));
      expect(plan.stops, isEmpty);
    });
  });

  // ── RouteState ──────────────────────────────────────────────────────────────
  group('RouteState.copyWith', () {
    const initial = RouteState();

    test('isLoading updates correctly', () {
      final s = initial.copyWith(isLoading: true);
      expect(s.isLoading, isTrue);
      expect(s.messages, isEmpty);
    });

    test('clearRoute removes currentRoute', () {
      final route = RoutePlan.fromJson(_routeJson());
      final withRoute = initial.copyWith(currentRoute: route);
      expect(withRoute.currentRoute, isNotNull);

      final cleared = withRoute.copyWith(clearRoute: true);
      expect(cleared.currentRoute, isNull);
    });

    test('error clears on next copyWith without error', () {
      final withError = initial.copyWith(error: 'oops');
      expect(withError.error, 'oops');
      final cleared = withError.copyWith(isLoading: false);
      expect(cleared.error, isNull);
    });

    test('messages append correctly', () {
      const msg = ChatMessage(text: 'hello', isUser: true);
      final s = initial.copyWith(messages: [msg]);
      expect(s.messages, hasLength(1));
      expect(s.messages.first.text, 'hello');
    });
  });

  // ── RouteNotifier ───────────────────────────────────────────────────────────
  group('RouteNotifier', () {
    late _FakeClaudeService fakeService;
    late ProviderContainer container;

    setUp(() {
      fakeService = _FakeClaudeService();
      container = ProviderContainer(
        overrides: [
          claudeServiceProvider.overrideWithValue(fakeService),
        ],
      );
    });

    tearDown(() => container.dispose());

    test('initial state is empty', () {
      final state = container.read(routeProvider);
      expect(state.messages, isEmpty);
      expect(state.currentRoute, isNull);
      expect(state.isLoading, isFalse);
    });

    test('sendMessage on success updates route and messages', () async {
      fakeService.result = RoutePlan.fromJson(_routeJson());
      await container.read(routeProvider.notifier).sendMessage('LA to SF');

      final state = container.read(routeProvider);
      expect(state.isLoading, isFalse);
      expect(state.currentRoute, isNotNull);
      expect(state.messages, hasLength(2));
      expect(state.messages.first.isUser, isTrue);
      expect(state.messages.last.isUser, isFalse);
      expect(state.error, isNull);
    });

    test('sendMessage on error sets error message', () async {
      fakeService.error = Exception('network error');
      await container.read(routeProvider.notifier).sendMessage('bad query');

      final state = container.read(routeProvider);
      expect(state.isLoading, isFalse);
      expect(state.currentRoute, isNull);
      expect(state.error, isNotNull);
      expect(state.messages, hasLength(2));
      expect(state.messages.last.text, contains('⚠'));
    });

    test('clear resets to empty state', () async {
      fakeService.result = RoutePlan.fromJson(_routeJson());
      await container.read(routeProvider.notifier).sendMessage('LA to SF');
      container.read(routeProvider.notifier).clear();

      final state = container.read(routeProvider);
      expect(state.messages, isEmpty);
      expect(state.currentRoute, isNull);
    });
  });
}
