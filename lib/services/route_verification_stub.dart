import '../models/route_plan.dart';
import 'route_verification_contract.dart';

RouteVerificationService createRouteVerificationService() =>
    _NoopRouteVerificationService();

class _NoopRouteVerificationService implements RouteVerificationService {
  @override
  Future<RoutePlan> verify(RoutePlan plan) async => plan;
}
