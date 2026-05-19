import 'package:flutter/material.dart';

enum StopType { start, food, fuel, attraction, rest, end }

class Stop {
  final String name;
  final StopType type;
  final String description;
  final String? detour;
  final double lat;
  final double lng;

  const Stop({
    required this.name,
    required this.type,
    required this.description,
    this.detour,
    required this.lat,
    required this.lng,
  });

  factory Stop.fromJson(Map<String, dynamic> json) => Stop(
        name: json['name'] as String,
        type: _parseType(json['type'] as String),
        description: json['description'] as String,
        detour: json['detour'] as String?,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': label,
        'description': description,
        if (detour != null) 'detour': detour,
        'lat': lat,
        'lng': lng,
      };

  static StopType _parseType(String raw) => switch (raw) {
        'start' => StopType.start,
        'food' => StopType.food,
        'fuel' => StopType.fuel,
        'attraction' => StopType.attraction,
        'rest' => StopType.rest,
        _ => StopType.end,
      };

  Color get color => switch (type) {
        StopType.start => const Color(0xFF185FA5),
        StopType.end => const Color(0xFFA32D2D),
        StopType.food => const Color(0xFF3B6D11),
        StopType.fuel => const Color(0xFF854F0B),
        StopType.attraction => const Color(0xFF534AB7),
        StopType.rest => const Color(0xFF0F6E56),
      };

  IconData get icon => switch (type) {
        StopType.start => Icons.flag_rounded,
        StopType.end => Icons.location_on_rounded,
        StopType.food => Icons.restaurant_rounded,
        StopType.fuel => Icons.local_gas_station_rounded,
        StopType.attraction => Icons.camera_alt_rounded,
        StopType.rest => Icons.weekend_rounded,
      };

  String get label => switch (type) {
        StopType.start => 'start',
        StopType.end => 'end',
        StopType.food => 'food',
        StopType.fuel => 'fuel',
        StopType.attraction => 'attraction',
        StopType.rest => 'rest',
      };
}
