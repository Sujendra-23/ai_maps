import '../models/route_plan.dart';

abstract class RouteVerificationService {
  Future<RoutePlan> verify(RoutePlan plan);
}
