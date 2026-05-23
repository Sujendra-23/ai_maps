import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/route_plan.dart';
import '../models/stop.dart';
import '../services/claude_service.dart';
import '../services/preferences_service.dart';
import '../services/route_verification_service.dart';
import 'auth_provider.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  const ChatMessage({required this.text, required this.isUser});
}

class RouteState {
  final List<ChatMessage> messages;
  final RoutePlan? currentRoute;
  final bool isLoading;
  final String? error;
  final bool isNavigating;
  final LatLng? userPosition;

  const RouteState({
    this.messages = const [],
    this.currentRoute,
    this.isLoading = false,
    this.error,
    this.isNavigating = false,
    this.userPosition,
  });

  RouteState copyWith({
    List<ChatMessage>? messages,
    RoutePlan? currentRoute,
    bool clearRoute = false,
    bool? isLoading,
    String? error,
    bool? isNavigating,
    LatLng? userPosition,
    bool clearPosition = false,
  }) =>
      RouteState(
        messages: messages ?? this.messages,
        currentRoute: clearRoute ? null : (currentRoute ?? this.currentRoute),
        isLoading: isLoading ?? this.isLoading,
        error: error,
        isNavigating: isNavigating ?? this.isNavigating,
        userPosition:
            clearPosition ? null : (userPosition ?? this.userPosition),
      );
}

class RouteNotifier extends StateNotifier<RouteState> {
  final ClaudeService _ai;
  final RouteVerificationService _routeVerifier;
  final PreferencesService _prefs;

  RouteNotifier(this._ai, this._routeVerifier, this._prefs)
      : super(const RouteState());

  Future<void> sendMessage(String text) async {
    // Snapshot history and current route BEFORE mutating state so the API
    // call receives the previous turns, not the one being submitted now.
    final history = state.messages
        .map((m) => {
              'role': m.isUser ? 'user' : 'assistant',
              'content': m.text,
            })
        .toList();
    final currentRoute = state.currentRoute;

    state = state.copyWith(
      messages: [...state.messages, ChatMessage(text: text, isUser: true)],
      isLoading: true,
      error: null,
    );

    try {
      RoutePlan draftRoute;
      try {
        draftRoute = await _ai.planRoute(
          text,
          lat: state.userPosition?.latitude,
          lng: state.userPosition?.longitude,
          history: history,
          currentRoute: currentRoute,
          preferencesContext: _prefs.getPreferencesContext(),
        );
      } catch (e) {
        if (e.toString().contains('Failed to parse route response')) {
          // Not a route request — answer conversationally.
          final reply = await _ai.chat(text, history: history);
          state = state.copyWith(
            messages: [...state.messages, ChatMessage(text: reply, isUser: false)],
            isLoading: false,
          );
          return;
        }
        rethrow;
      }

      final fixed = _fixCoordinates(draftRoute, state.userPosition, text);
      final route = await _routeVerifier.verify(fixed);

      // Persist this trip so preferences grow over time.
      _prefs.saveTrip(route);

      final aiMsg = ChatMessage(text: route.summary, isUser: false);
      state = state.copyWith(
        messages: [...state.messages, aiMsg],
        currentRoute: route,
        isLoading: false,
      );
    } catch (e) {
      final errMsg = ChatMessage(
        text: _messageForError(e),
        isUser: false,
      );
      state = state.copyWith(
        messages: [...state.messages, errMsg],
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  String _messageForError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('invalid_api_key')) {
      return '⚠ Groq rejected the API key. Rotate it, pass the new key with --dart-define, then restart the app.';
    }
    if (text.contains('verify') ||
        text.contains('geocode') ||
        text.contains('directions') ||
        text.contains('maps')) {
      return '⚠ I drafted a route, but Google Maps could not verify the places. Try a more specific origin, destination, or stop request.';
    }
    return '⚠ Couldn\'t plan that route. Check your API keys and try again.';
  }

  RoutePlan _fixCoordinates(RoutePlan route, LatLng? userPos, String msg) {
    if (route.stops.isEmpty) return route;
    final stops = List<Stop>.from(route.stops);
    bool changed = false;

    // Always snap the start stop to the user's exact GPS pin.
    if (userPos != null && stops.first.type == StopType.start) {
      stops[0] = Stop(
        name: stops[0].name,
        type: stops[0].type,
        description: stops[0].description,
        detour: stops[0].detour,
        lat: userPos.latitude,
        lng: userPos.longitude,
      );
      changed = true;
    }

    // For round trips, force the end stop back to the exact same pin as start.
    final lower = msg.toLowerCase();
    final isRoundTrip = lower.contains('round trip') ||
        lower.contains('round-trip') ||
        lower.contains('back to start') ||
        lower.contains('back home') ||
        lower.contains('return to') ||
        lower.contains('loop');
    if (isRoundTrip && stops.length >= 2 && stops.last.type == StopType.end) {
      stops[stops.length - 1] = Stop(
        name: stops.last.name,
        type: stops.last.type,
        description: stops.last.description,
        detour: stops.last.detour,
        lat: stops.first.lat,
        lng: stops.first.lng,
      );
      changed = true;
    }

    if (!changed) return route;
    return RoutePlan(
      origin: route.origin,
      destination: route.destination,
      totalDistance: route.totalDistance,
      totalTime: route.totalTime,
      summary: route.summary,
      stops: stops,
    );
  }

  void startNavigation() => state = state.copyWith(isNavigating: true);
  void stopNavigation() =>
      state = state.copyWith(isNavigating: false, clearPosition: true);
  void updatePosition(double lat, double lng) =>
      state = state.copyWith(userPosition: LatLng(lat, lng));
  void clear() => state = const RouteState();
}

final claudeServiceProvider = Provider<ClaudeService>((_) => ClaudeService());

final routeVerificationServiceProvider = Provider<RouteVerificationService>(
  (_) => createRouteVerificationService(),
);

final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  final service = PreferencesService();
  // Sync immediately with the current auth state
  final initialUser = ref.read(authStateProvider).valueOrNull;
  service.syncWithUser(initialUser);
  // Re-sync whenever the signed-in user changes
  ref.listen<AsyncValue<User?>>(authStateProvider, (_, next) {
    next.whenData((user) => service.syncWithUser(user));
  });
  return service;
});

final routeProvider = StateNotifierProvider<RouteNotifier, RouteState>((ref) {
  return RouteNotifier(
    ref.watch(claudeServiceProvider),
    ref.watch(routeVerificationServiceProvider),
    ref.watch(preferencesServiceProvider),
  );
});
