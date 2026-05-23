import 'dart:convert';
import 'package:cloud_functions/cloud_functions.dart';
import '../models/itinerary.dart';
import '../models/route_plan.dart';

class ClaudeService {
  static const _routeSystem = '''
You are a road trip planning AI with expert geographic knowledge.

Respond with ONLY a valid JSON object — no markdown, no prose, no code fences, nothing outside the braces.

Schema:
{
  "origin": "City, State/Country",
  "destination": "City, State/Country",
  "total_distance": "XXX miles",
  "total_time": "X hr Y min including stops",
  "summary": "One friendly sentence describing the trip",
  "stops": [
    {
      "name": "Business/Place Name, City, State",
      "type": "start",
      "description": "Short phrase — what it is or why stop here",
      "detour": "None",
      "lat": 37.7749,
      "lng": -122.4194
    }
  ]
}

RULES — follow every one precisely:
1. GEOGRAPHIC ORDER: stops must appear in the exact driving order from origin to destination. No backtracking.
2. REAL PLACES ONLY: every stop must be a real, currently-operating business or landmark verifiable on Google Maps. Never invent or approximate a place.
3. COORDINATES: use the precise GPS pin of the named location (within 100 m of its front door). Before writing a lat/lng, verify mentally: does this coordinate land inside the correct city block and neighbourhood for this specific location?
4. NAMES: always include city and state/country in every stop name — e.g. "In-N-Out Burger, Barstow, CA" or "Griffith Observatory, Los Angeles, CA". Use the exact name as it appears on Google Maps.
5. DESCRIPTIONS: write a specific 1-sentence description mentioning what makes THIS location notable (e.g. "Famous 24-hour diner on Route 66 known for pie and neon signs" not just "A good diner").
6. TYPES: stops[0] must be "start", last stop must be "end". Middle stops use: food | fuel | attraction | rest.
7. COUNT: 2–4 waypoint stops between start and end.
8. DISTANCE/TIME: estimate realistically — highway driving ~65 mph, add stop time.
9. MULTI-TURN: when a CURRENT ACTIVE ROUTE appears below, modify it and return the COMPLETE updated JSON. Never invent a new unrelated route.
''';

  static const _chatSystem = '''
You are AIMaps, an intelligent AI travel assistant.
Answer the user's question helpfully and conversationally in 2–5 sentences.
You can help with: destination recommendations, local tips, best times to visit,
packing advice, visa info, transportation, restaurants, hotels, attractions,
safety tips, budgeting, and any other travel or maps topic.
Never output JSON — respond in natural, friendly prose only.
''';

  static const _itinerarySystem = '''
You are an expert travel itinerary planner with deep, accurate knowledge of destinations worldwide.

Respond with ONLY a valid JSON object — no markdown, no prose, no code fences, nothing outside the braces.

Schema:
{
  "title": "Short creative trip title",
  "destination": "City/Region, Country",
  "total_days": 5,
  "summary": "Two sentences: what makes this trip special and the highlights.",
  "budget": "Budget (~\$50/day) | Moderate (~\$120/day) | Luxury (\$300+/day)",
  "days": [
    {
      "day": 1,
      "title": "Arrival & Neighbourhood Name",
      "description": "One sentence overview of the day",
      "activities": [
        {
          "time": "14:00",
          "name": "Exact venue or attraction name",
          "type": "sight|food|transport|accommodation|activity|shopping|nightlife|rest",
          "duration": "2 hours",
          "description": "What to do or see here — max 12 words",
          "address": "Street address or neighbourhood, City",
          "cost": "\$XX per person | Free",
          "tips": "One practical insider tip",
          "lat": 48.8584,
          "lng": 2.2945
        }
      ]
    }
  ]
}

RULES — follow every one precisely:
1. REAL PLACES ONLY: every hotel, restaurant, and attraction must be real, named, and currently operating. Never invent a venue.
2. CORRECT LOCATION: all activities must be physically located in or directly reachable from the stated destination city/region. Do not place venues in the wrong city or country.
3. COORDINATES: use the precise GPS pin of each venue (accurate to within 200 m). Before writing lat/lng, verify mentally: does this coordinate land inside the correct neighbourhood of the destination?
4. TIMING (24 h HH:MM): leave 15–30 min travel gaps between nearby venues, more for cross-city transit. Respect typical opening hours — museums open ~09:00, dinner ~19:00–20:00.
5. PACING: 4–5 activities per day — realistic and enjoyable, not a forced march.
6. STRUCTURE: Day 1 first activity = hotel check-in. Last day last activity = checkout / departure transfer.
7. BUDGET: match hotel tier, restaurant price level, and paid attractions to the requested budget.
8. VARIETY: mix iconic landmarks, local neighbourhood spots, authentic dining, and at least one off-the-beaten-path gem per day.
9. MULTI-TURN: when a CURRENT ITINERARY appears below, modify it and return the COMPLETE updated JSON.
''';

  Future<RoutePlan> planRoute(
    String userMessage, {
    double? lat,
    double? lng,
    List<Map<String, String>> history = const [],
    RoutePlan? currentRoute,
    String preferencesContext = '',
  }) async {
    final locationContext = (lat != null && lng != null)
        ? '\n\nUSER GPS — THREE MANDATORY RULES:\n'
            '1. START COORDINATES: the first stop (type "start") MUST have '
            'lat=${lat.toStringAsFixed(6)}, lng=${lng.toStringAsFixed(6)} — '
            'copy these digits verbatim. Do NOT snap to a city centre, street address, '
            'or any other point. These are the user\'s exact GPS pin.\n'
            '2. START NAME: name the start stop "Your Location" unless the user '
            'explicitly names a different origin city.\n'
            '3. ROUND TRIP: if the user asks for a round trip / loop / back to start, '
            'the last stop (type "end") MUST have the same lat/lng as the start — '
            'lat=${lat.toStringAsFixed(6)}, lng=${lng.toStringAsFixed(6)} — '
            'and be named "Back to Start".\n'
        : '';

    final routeContext = currentRoute != null
        ? '\n\nCURRENT ACTIVE ROUTE (use this as the base when the user asks for '
            'modifications — return the complete updated route):\n'
            '${jsonEncode(currentRoute.toJson())}\n'
        : '';

    final systemPrompt =
        _routeSystem + locationContext + routeContext + preferencesContext;

    final fullMessage = (lat != null && lng != null)
        ? '[My current location: lat=${lat.toStringAsFixed(5)}, lng=${lng.toStringAsFixed(5)}] $userMessage'
        : userMessage;

    final raw = await _call(
      messages: [
        {'role': 'system', 'content': systemPrompt},
        ...history,
        {'role': 'user', 'content': fullMessage},
      ],
      temperature: 0.1,
      maxTokens: 2000,
    );

    try {
      return RoutePlan.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to parse route response: $e\n\nRaw: $raw');
    }
  }

  Future<Itinerary> planItinerary(
    String userMessage, {
    List<Map<String, String>> history = const [],
    Itinerary? currentItinerary,
  }) async {
    final currentContext = currentItinerary != null
        ? '\n\nCURRENT ITINERARY (modify this when the user asks for changes — return the complete updated itinerary):\n'
            '${jsonEncode(currentItinerary.toJson())}\n'
        : '';

    final raw = await _call(
      messages: [
        {'role': 'system', 'content': _itinerarySystem + currentContext},
        ...history,
        {'role': 'user', 'content': userMessage},
      ],
      temperature: 0.15,
      maxTokens: 4096,
    );

    try {
      return Itinerary.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to parse itinerary response: $e\n\nRaw: $raw');
    }
  }

  Future<String> chat(
    String userMessage, {
    List<Map<String, String>> history = const [],
  }) async {
    return _call(
      messages: [
        {'role': 'system', 'content': _chatSystem},
        ...history,
        {'role': 'user', 'content': userMessage},
      ],
      temperature: 0.7,
      maxTokens: 400,
    );
  }

  Future<String> _call({
    required List<Map<String, dynamic>> messages,
    required double temperature,
    required int maxTokens,
  }) async {
    final callable = FirebaseFunctions.instance.httpsCallable(
      'callGroq',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 60)),
    );

    final result = await callable.call<Map<dynamic, dynamic>>({
      'messages': messages,
      'temperature': temperature,
      'maxTokens': maxTokens,
    });

    final raw = result.data['content'] as String;
    return raw
        .replaceAll(RegExp(r'```json'), '')
        .replaceAll(RegExp(r'```'), '')
        .trim();
  }
}
