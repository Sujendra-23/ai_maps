import 'package:flutter/material.dart';

enum ActivityType {
  sight,
  food,
  transport,
  accommodation,
  activity,
  shopping,
  nightlife,
  rest,
}

class ItineraryActivity {
  final String name;
  final String time;
  final String duration;
  final ActivityType type;
  final String description;
  final String? address;
  final String? cost;
  final String? tips;
  final double? lat;
  final double? lng;

  const ItineraryActivity({
    required this.name,
    required this.time,
    required this.duration,
    required this.type,
    required this.description,
    this.address,
    this.cost,
    this.tips,
    this.lat,
    this.lng,
  });

  factory ItineraryActivity.fromJson(Map<String, dynamic> json) =>
      ItineraryActivity(
        name: json['name'] as String,
        time: json['time'] as String? ?? '',
        duration: json['duration'] as String? ?? '',
        type: _parseType(json['type'] as String? ?? 'activity'),
        description: json['description'] as String? ?? '',
        address: json['address'] as String?,
        cost: json['cost'] as String?,
        tips: json['tips'] as String?,
        lat: (json['lat'] as num?)?.toDouble(),
        lng: (json['lng'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'time': time,
        'duration': duration,
        'type': type.name,
        'description': description,
        if (address != null) 'address': address,
        if (cost != null) 'cost': cost,
        if (tips != null) 'tips': tips,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
      };

  static ActivityType _parseType(String raw) => switch (raw) {
        'sight' => ActivityType.sight,
        'food' => ActivityType.food,
        'transport' => ActivityType.transport,
        'accommodation' => ActivityType.accommodation,
        'shopping' => ActivityType.shopping,
        'nightlife' => ActivityType.nightlife,
        'rest' => ActivityType.rest,
        _ => ActivityType.activity,
      };

  Color get color => switch (type) {
        ActivityType.sight => const Color(0xFF534AB7),
        ActivityType.food => const Color(0xFF3B6D11),
        ActivityType.transport => const Color(0xFF0F6E56),
        ActivityType.accommodation => const Color(0xFF185FA5),
        ActivityType.activity => const Color(0xFF854F0B),
        ActivityType.shopping => const Color(0xFF8B2252),
        ActivityType.nightlife => const Color(0xFF4A1A6E),
        ActivityType.rest => const Color(0xFF2E5F5F),
      };

  IconData get icon => switch (type) {
        ActivityType.sight => Icons.camera_alt_rounded,
        ActivityType.food => Icons.restaurant_rounded,
        ActivityType.transport => Icons.directions_car_rounded,
        ActivityType.accommodation => Icons.hotel_rounded,
        ActivityType.activity => Icons.attractions_rounded,
        ActivityType.shopping => Icons.shopping_bag_rounded,
        ActivityType.nightlife => Icons.nightlife_rounded,
        ActivityType.rest => Icons.self_improvement_rounded,
      };

  String get typeLabel => switch (type) {
        ActivityType.sight => 'Sightseeing',
        ActivityType.food => 'Dining',
        ActivityType.transport => 'Transport',
        ActivityType.accommodation => 'Stay',
        ActivityType.activity => 'Activity',
        ActivityType.shopping => 'Shopping',
        ActivityType.nightlife => 'Nightlife',
        ActivityType.rest => 'Rest',
      };
}

class ItineraryDay {
  final int day;
  final String title;
  final String? description;
  final List<ItineraryActivity> activities;

  const ItineraryDay({
    required this.day,
    required this.title,
    this.description,
    required this.activities,
  });

  factory ItineraryDay.fromJson(Map<String, dynamic> json) => ItineraryDay(
        day: json['day'] as int,
        title: json['title'] as String,
        description: json['description'] as String?,
        activities: (json['activities'] as List<dynamic>)
            .map((a) => ItineraryActivity.fromJson(a as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'day': day,
        'title': title,
        if (description != null) 'description': description,
        'activities': activities.map((a) => a.toJson()).toList(),
      };
}

class Itinerary {
  final String title;
  final String destination;
  final int totalDays;
  final String summary;
  final String? budget;
  final List<ItineraryDay> days;

  const Itinerary({
    required this.title,
    required this.destination,
    required this.totalDays,
    required this.summary,
    this.budget,
    required this.days,
  });

  factory Itinerary.fromJson(Map<String, dynamic> json) => Itinerary(
        title: json['title'] as String,
        destination: json['destination'] as String,
        totalDays: json['total_days'] as int,
        summary: json['summary'] as String,
        budget: json['budget'] as String?,
        days: (json['days'] as List<dynamic>)
            .map((d) => ItineraryDay.fromJson(d as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'destination': destination,
        'total_days': totalDays,
        'summary': summary,
        if (budget != null) 'budget': budget,
        'days': days.map((d) => d.toJson()).toList(),
      };
}
