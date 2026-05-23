import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/itinerary.dart';
import '../services/claude_service.dart';
import 'route_provider.dart' show claudeServiceProvider;

class ItineraryMessage {
  final String text;
  final bool isUser;
  const ItineraryMessage({required this.text, required this.isUser});
}

class ItineraryState {
  final List<ItineraryMessage> messages;
  final Itinerary? currentItinerary;
  final bool isLoading;
  final String? error;
  final int selectedDay;

  const ItineraryState({
    this.messages = const [],
    this.currentItinerary,
    this.isLoading = false,
    this.error,
    this.selectedDay = 0,
  });

  ItineraryState copyWith({
    List<ItineraryMessage>? messages,
    Itinerary? currentItinerary,
    bool clearItinerary = false,
    bool? isLoading,
    String? error,
    int? selectedDay,
  }) =>
      ItineraryState(
        messages: messages ?? this.messages,
        currentItinerary:
            clearItinerary ? null : (currentItinerary ?? this.currentItinerary),
        isLoading: isLoading ?? this.isLoading,
        error: error,
        selectedDay: selectedDay ?? this.selectedDay,
      );
}

class ItineraryNotifier extends StateNotifier<ItineraryState> {
  final ClaudeService _ai;

  ItineraryNotifier(this._ai) : super(const ItineraryState());

  Future<void> sendMessage(String text) async {
    final history = state.messages
        .map((m) => {'role': m.isUser ? 'user' : 'assistant', 'content': m.text})
        .toList();
    final current = state.currentItinerary;

    state = state.copyWith(
      messages: [...state.messages, ItineraryMessage(text: text, isUser: true)],
      isLoading: true,
      error: null,
    );

    try {
      final itinerary = await _ai.planItinerary(
        text,
        history: history,
        currentItinerary: current,
      );
      state = state.copyWith(
        messages: [
          ...state.messages,
          ItineraryMessage(text: itinerary.summary, isUser: false),
        ],
        currentItinerary: itinerary,
        isLoading: false,
        selectedDay: 0,
      );
    } catch (e) {
      state = state.copyWith(
        messages: [
          ...state.messages,
          ItineraryMessage(text: _messageForError(e), isUser: false),
        ],
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  String _messageForError(Object e) {
    final text = e.toString().toLowerCase();
    if (text.contains('invalid_api_key')) {
      return '⚠ API key rejected. Check your Groq key and restart the app.';
    }
    return '⚠ Couldn\'t plan that itinerary. Please try again with more detail.';
  }

  void selectDay(int index) => state = state.copyWith(selectedDay: index);
  void clear() => state = const ItineraryState();
}

final itineraryProvider =
    StateNotifierProvider<ItineraryNotifier, ItineraryState>((ref) {
  return ItineraryNotifier(ref.watch(claudeServiceProvider));
});
