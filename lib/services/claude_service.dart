import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants.dart';
import '../models/route_plan.dart';

class ClaudeService {
  static const _system = '''
You are a smart travel route planning AI. When the user describes a trip, respond with a route plan including real GPS coordinates.

ALWAYS respond with ONLY valid JSON — no markdown, no explanation, no code fences:
{
  "origin": "City, State",
  "destination": "City, State",
  "total_distance": "XXX miles",
  "total_time": "X hr Y min (with stops)",
  "summary": "A friendly 1-sentence summary of the route",
  "stops": [
    {
      "name": "Exact place name, City, State",
      "type": "start",
      "description": "8 words max description",
      "detour": "None",
      "lat": 37.7749,
      "lng": -122.4194
    }
  ]
}

Rules:
- stops[0] must have type "start", last stop type "end"
- Include 2-4 stops in between matching what the user asked
- Types: start | food | fuel | attraction | rest | end
- CRITICAL: For every stop, include city and state in the name field — e.g. "In-N-Out Burger, Barstow, CA" not just "In-N-Out Burger". This ensures the place is found on the map.
- Use REAL, accurate GPS coordinates for every location — these are shown on the map
- detour: "None" or "X min detour" from the main route
''';

  Future<RoutePlan> planRoute(String userMessage,
      {double? lat, double? lng}) async {
    final uri = Uri.parse(AppConstants.groqApiUrl);

    final locationContext = (lat != null && lng != null)
        ? '\n\nUSER LOCATION (mandatory): The user is physically at lat=$lat, lng=$lng. '
            'Use these EXACT coordinates as the trip start unless they name a different city. '
            'The "start" stop must use lat=$lat, lng=$lng.\n'
        : '';

    // Prepend location to the user message so it appears in conversation context too
    final fullMessage = (lat != null && lng != null)
        ? '[My current location: lat=${lat.toStringAsFixed(5)}, lng=${lng.toStringAsFixed(5)}] $userMessage'
        : userMessage;

    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${AppConstants.groqApiKey}',
          },
          body: jsonEncode({
            'model': AppConstants.groqModel,
            'messages': [
              {'role': 'system', 'content': _system + locationContext},
              {'role': 'user', 'content': fullMessage},
            ],
            'temperature': 0.2,
            'max_tokens': 1024,
          }),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception(
          'Groq API returned ${response.statusCode}:\n${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final raw = data['choices'][0]['message']['content'] as String;
    final cleaned = raw
        .replaceAll(RegExp(r'```json'), '')
        .replaceAll(RegExp(r'```'), '')
        .trim();

    try {
      return RoutePlan.fromJson(jsonDecode(cleaned) as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to parse route response: $e\n\nRaw: $cleaned');
    }
  }
}
