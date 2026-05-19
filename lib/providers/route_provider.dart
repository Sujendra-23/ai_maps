import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/route_plan.dart';
import '../services/claude_service.dart';
import '../services/route_verification_service.dart';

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
  RouteNotifier(this._ai, this._routeVerifier) : super(const RouteState());

  Future<void> sendMessage(String text) async {
    final userMsg = ChatMessage(text: text, isUser: true);
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isLoading: true,
      error: null,
    );

    try {
      final draftRoute = await _ai.planRoute(
        text,
        lat: state.userPosition?.latitude,
        lng: state.userPosition?.longitude,
      );
      final route = await _routeVerifier.verify(draftRoute);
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

final routeProvider = StateNotifierProvider<RouteNotifier, RouteState>((ref) {
  return RouteNotifier(
    ref.watch(claudeServiceProvider),
    ref.watch(routeVerificationServiceProvider),
  );
});
