import 'dart:async';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js' as js;
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/stop.dart';

class MapsService {
  Future<List<LatLng>> getRoutePolyline(List<Stop> stops) async {
    if (stops.length < 2) return [];
    final completer = Completer<List<LatLng>>();
    try {
      final coordsStr = stops.map((s) => '${s.lng},${s.lat}').join(';');
      debugPrint('fetchOSRMRoute: $coordsStr');

      js.context.callMethod('fetchOSRMRoute', [
        coordsStr,
        js.JsFunction.withThis((_, js.JsArray arr) {
          final points = <LatLng>[];
          for (int i = 0; i + 1 < arr.length; i += 2) {
            points.add(LatLng(
              (arr[i] as num).toDouble(),
              (arr[i + 1] as num).toDouble(),
            ));
          }
          debugPrint('Route: ${points.length} points');
          completer.complete(points);
        }),
      ]);
    } catch (e) {
      debugPrint('Route error: $e');
      completer.complete([]);
    }
    return completer.future.timeout(
      const Duration(seconds: 15),
      onTimeout: () => [],
    );
  }
}
