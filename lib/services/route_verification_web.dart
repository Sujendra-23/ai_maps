import 'dart:async';
import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js' as js;

import '../models/route_plan.dart';
import 'route_verification_contract.dart';

RouteVerificationService createRouteVerificationService() =>
    _WebRouteVerificationService();

class _WebRouteVerificationService implements RouteVerificationService {
  @override
  Future<RoutePlan> verify(RoutePlan plan) async {
    final completer = Completer<RoutePlan>();

    try {
      js.context.callMethod('verifyRoutePlan', [
        jsonEncode(plan.toJson()),
        js.JsFunction.withThis((_, dynamic resultJson, dynamic error) {
          if (completer.isCompleted) return;
          if (error != null || resultJson == null) {
            // Verification unavailable — show Groq draft as-is
            completer.complete(plan);
            return;
          }
          try {
            final data =
                jsonDecode(resultJson as String) as Map<String, dynamic>;
            completer.complete(RoutePlan.fromJson(data));
          } catch (_) {
            completer.complete(plan); // parse failed, use draft
          }
        }),
      ]);
    } catch (_) {
      return plan; // verifyRoutePlan not available, use draft
    }

    return completer.future.timeout(
      const Duration(seconds: 25),
      onTimeout: () => plan, // timed out, use draft
    );
  }
}
