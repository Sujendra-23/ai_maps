import 'dart:async';
import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js' as js;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/route_plan.dart';

class PreferencesService {
  static const _key = 'ai_maps_user_prefs';
  static const _maxTrips = 6;

  User? _currentUser;

  DocumentReference<Map<String, dynamic>>? get _userDoc {
    if (_currentUser == null) return null;
    try {
      return FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser!.uid)
          .collection('data')
          .doc('trips');
    } catch (_) {
      return null;
    }
  }

  // ── Auth sync ────────────────────────────────────────────────────────────────

  Future<void> syncWithUser(User? user) async {
    _currentUser = user;
    if (user == null) return;
    final doc = _userDoc;
    if (doc == null) return;
    try {
      final snap = await doc.get();
      if (snap.exists) {
        final cloudTrips = List<Map<String, dynamic>>.from(
          ((snap.data()?['trips'] as List?) ?? [])
              .cast<Map<String, dynamic>>(),
        );
        if (cloudTrips.isNotEmpty) {
          // Cloud is the source of truth — mirror it to localStorage
          _writeLocal(cloudTrips);
          return;
        }
      }
      // No cloud data yet — push local trips up
      final local = loadTrips();
      if (local.isNotEmpty) {
        await doc.set({'trips': local});
      }
    } catch (_) {}
  }

  // ── Persistence ─────────────────────────────────────────────────────────────

  List<Map<String, dynamic>> loadTrips() {
    try {
      final raw =
          js.context['localStorage'].callMethod('getItem', [_key]) as String?;
      if (raw == null) return [];
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return List<Map<String, dynamic>>.from(data['trips'] as List);
    } catch (_) {
      return [];
    }
  }

  void _writeLocal(List<Map<String, dynamic>> trips) {
    try {
      js.context['localStorage'].callMethod('setItem', [
        _key,
        jsonEncode({'trips': trips.take(_maxTrips).toList()}),
      ]);
    } catch (_) {}
  }

  void saveTrip(RoutePlan route) {
    try {
      final trips = loadTrips();

      final waypoints = route.stops
          .where((s) => s.label != 'start' && s.label != 'end')
          .map((s) => {
                'name': s.name,
                'type': s.label,
                'description': s.description,
              })
          .toList();

      trips.insert(0, {
        'from': route.origin,
        'to': route.destination,
        'stops': waypoints,
      });

      final trimmed = trips.take(_maxTrips).toList();
      _writeLocal(trimmed);

      final doc = _userDoc;
      if (doc != null) {
        unawaited(doc.set({'trips': trimmed}));
      }
    } catch (_) {}
  }

  // ── System-prompt context ────────────────────────────────────────────────────

  String getPreferencesContext() {
    final trips = loadTrips();
    if (trips.isEmpty) return '';

    final buf = StringBuffer();
    buf.writeln(
        '\n\nUSER TRAVEL HISTORY & TASTE PROFILE (use this to personalise stop suggestions):');

    for (final trip in trips) {
      final from = trip['from'] as String;
      final to = trip['to'] as String;
      final stops =
          (trip['stops'] as List<dynamic>).cast<Map<String, dynamic>>();
      if (stops.isEmpty) continue;

      final stopStr = stops.map((s) => '${s['name']} [${s['type']}]').join(', ');
      buf.writeln('• $from → $to: $stopStr');
    }

    buf.write(
      'When planning NEW trips, infer the user\'s preferences from the history above '
      '(e.g. cuisine styles, attraction types, vibe) and proactively include similar '
      'stops they are likely to enjoy — even if they did not explicitly ask for them.',
    );

    return buf.toString();
  }

  // ── Personalised UI tips ─────────────────────────────────────────────────────

  bool get hasHistory => loadTrips().isNotEmpty;

  List<(String, IconData)> getPersonalizedTips() {
    final trips = loadTrips();
    if (trips.isEmpty) return [];

    final typeCounts = <String, int>{};
    for (final trip in trips) {
      for (final stop
          in (trip['stops'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        final t = stop['type'] as String;
        typeCounts[t] = (typeCounts[t] ?? 0) + 1;
      }
    }

    final last = trips.first;
    final fromCity = (last['from'] as String).split(',').first;
    final toCity = (last['to'] as String).split(',').first;

    final tips = <(String, IconData)>[];

    tips.add((
      'Plan a trip similar to my $fromCity → $toCity drive',
      Icons.route_rounded,
    ));

    final sortedTypes = typeCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (final entry in sortedTypes) {
      if (tips.length >= 4) break;
      final tip = _tipForType(entry.key, fromCity);
      if (tip != null) tips.add(tip);
    }

    return tips;
  }

  static (String, IconData)? _tipForType(String type, String nearCity) =>
      switch (type) {
        'food' => (
            'Find top-rated local restaurants on a road trip near $nearCity',
            Icons.restaurant_rounded,
          ),
        'attraction' => (
            'Scenic drive with iconic viewpoints and landmarks',
            Icons.camera_alt_rounded,
          ),
        'fuel' => (
            'Long highway drive with fuel and stretch stops',
            Icons.local_gas_station_rounded,
          ),
        'rest' => (
            'Relaxed road trip with parks and rest areas',
            Icons.weekend_rounded,
          ),
        _ => null,
      };
}
