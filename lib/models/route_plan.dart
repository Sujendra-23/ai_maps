import 'stop.dart';

class RoutePlan {
  final String origin;
  final String destination;
  final String totalDistance;
  final String totalTime;
  final String summary;
  final List<Stop> stops;

  const RoutePlan({
    required this.origin,
    required this.destination,
    required this.totalDistance,
    required this.totalTime,
    required this.summary,
    required this.stops,
  });

  factory RoutePlan.fromJson(Map<String, dynamic> json) => RoutePlan(
        origin: json['origin'] as String,
        destination: json['destination'] as String,
        totalDistance: json['total_distance'] as String,
        totalTime: json['total_time'] as String,
        summary: json['summary'] as String,
        stops: (json['stops'] as List<dynamic>)
            .map((s) => Stop.fromJson(s as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'origin': origin,
        'destination': destination,
        'total_distance': totalDistance,
        'total_time': totalTime,
        'summary': summary,
        'stops': stops.map((s) => s.toJson()).toList(),
      };
}
