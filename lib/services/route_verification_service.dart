import 'route_verification_contract.dart';
import 'route_verification_stub.dart'
    if (dart.library.js) 'route_verification_web.dart' as impl;

export 'route_verification_contract.dart';

RouteVerificationService createRouteVerificationService() =>
    impl.createRouteVerificationService();
