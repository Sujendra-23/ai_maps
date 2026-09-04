import 'dart:math';
import 'dart:ui' as ui;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js' as js;
import '../providers/auth_provider.dart';
import '../providers/route_provider.dart';
import '../models/stop.dart';
import '../models/route_plan.dart';
import '../services/maps_service.dart';
import '../theme.dart';
import '../widgets/chat_sheet.dart';
import 'itinerary_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  GoogleMapController? _mapController;
  final _markers = <Marker>{};
  final _polylines = <Polyline>{};
  final _mapsService = MapsService();
  int? _locationWatchId;
  BitmapDescriptor? _blueDot;
  BitmapDescriptor? _navArrow;
  LatLng? _prevNavPos;
  double _bearing = 0;
  MapType _mapType = MapType.normal;
  bool _showMapTypes = false;
  bool _mapGesturesEnabled = true;
  bool _trafficEnabled = false;
  final _sheetController = DraggableScrollableController();
  double _sheetSize = 0.42;

  static const _defaultCamera = CameraPosition(
    target: LatLng(20, 0),
    zoom: 2,
  );

  @override
  void initState() {
    super.initState();
    Future.wait([_blueDotIcon(), _arrowIcon()]).then((icons) {
      _blueDot = icons[0];
      _navArrow = icons[1];
    });
    _sheetController.addListener(_onSheetChanged);
    // Sync initial sheet state once the widget tree is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_sheetController.isAttached) _onSheetChanged();
    });
  }

  void _moveToUserLocation() {
    js.context.callMethod('getCurrentLocation', [
      js.JsFunction.withThis((_, dynamic lat, dynamic lng) {
        if (lat == null || lng == null) return;
        final pos = LatLng((lat as num).toDouble(), (lng as num).toDouble());
        _mapController?.animateCamera(CameraUpdate.newLatLngZoom(pos, 13));
        ref
            .read(routeProvider.notifier)
            .updatePosition(pos.latitude, pos.longitude);
        if (!mounted) return;
        setState(() {
          _markers.removeWhere((m) => m.markerId.value == 'user_position');
          _markers.add(Marker(
            markerId: const MarkerId('user_position'),
            position: pos,
            icon: _blueDot ??
                BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure),
            zIndex: 100,
            infoWindow: const InfoWindow(title: 'You are here'),
          ));
        });
      }),
    ]);
  }

  void _onSheetChanged() {
    if (!_sheetController.isAttached) return;
    _setMapGesturesBlocked(_sheetController.size >= 0.80);
    final s = _sheetController.size;
    if (s != _sheetSize) setState(() => _sheetSize = s);
  }

  @override
  void dispose() {
    _sheetController.removeListener(_onSheetChanged);
    _sheetController.dispose();
    _stopLocationWatch();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
    ));

    ref.listen<RouteState>(routeProvider, (prev, next) {
      if (next.currentRoute != null &&
          next.currentRoute != prev?.currentRoute) {
        _renderRoute(next.currentRoute!);
      }
      if (next.currentRoute == null && prev?.currentRoute != null) {
        _clearMap();
      }
      // Update user position marker and follow camera
      if (next.userPosition != null && next.isNavigating) {
        _updateUserMarker(next.userPosition!);
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(next.userPosition!, 16),
        );
      }
      if (!next.isNavigating && prev?.isNavigating == true) {
        _removeUserMarker();
      }
    });

    final state = ref.watch(routeProvider);
    final hasRoute = state.currentRoute != null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Semantics(
            label: hasRoute
                ? 'Map showing your route with ${state.currentRoute!.stops.length} stops'
                : 'Map centered on your current location',
            child: GoogleMap(
              initialCameraPosition: _defaultCamera,
              onMapCreated: (c) async {
                _mapController = c;
                _applyMapStyle();
                _blueDot ??= await _blueDotIcon();
                _navArrow ??= await _arrowIcon();
                _moveToUserLocation();
              },
              markers: _markers,
              polylines: _polylines,
              mapType: _mapType,
              trafficEnabled: _trafficEnabled,
              myLocationEnabled: false,
              zoomControlsEnabled: true,
              compassEnabled: true,
              buildingsEnabled: true,
              zoomGesturesEnabled: _mapGesturesEnabled,
              scrollGesturesEnabled: _mapGesturesEnabled,
              rotateGesturesEnabled: _mapGesturesEnabled,
              tiltGesturesEnabled: _mapGesturesEnabled,
              mapToolbarEnabled: false,
              onTap: (_) {
                if (_showMapTypes) setState(() => _showMapTypes = false);
              },
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 160,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xCC080D1A), Colors.transparent],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  _Logo(),
                  const Spacer(),
                  if (hasRoute) ...[
                    _RecenterButton(onTap: _recenter),
                    const SizedBox(width: 8),
                  ],
                  const _AuthButton(),
                  const SizedBox(width: 8),
                  _ItineraryButton(
                    onTap: () => Navigator.push(
                      context,
                      PageRouteBuilder(
                        pageBuilder: (_, __, ___) =>
                            const ItineraryScreen(),
                        transitionsBuilder: (_, anim, __, child) =>
                            FadeTransition(opacity: anim, child: child),
                        transitionDuration:
                            const Duration(milliseconds: 300),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _LayersButton(
                    active: _showMapTypes,
                    onTap: () => setState(() => _showMapTypes = !_showMapTypes),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.3, end: 0),
          ),
          if (_showMapTypes)
            Positioned(
              top: MediaQuery.of(context).padding.top + 64,
              right: 16,
              child: _MapTypePanel(
                current: _mapType,
                trafficEnabled: _trafficEnabled,
                onSelect: (type) {
                  setState(() {
                    _mapType = type;
                    _showMapTypes = false;
                  });
                  _applyMapStyle();
                },
                onTrafficToggle: () => setState(() => _trafficEnabled = !_trafficEnabled),
              ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.1, end: 0),
            ),
          // Start / Stop navigation button — floats just above the sheet
          if (hasRoute)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              bottom: MediaQuery.of(context).size.height * _sheetSize + 12,
              left: 24,
              right: 24,
              child: _NavButton(
                isNavigating: state.isNavigating,
                onTap: state.isNavigating ? _stopNavigation : _startNavigation,
              ).animate().fadeIn().slideY(begin: 0.3, end: 0),
            ),
          ChatSheet(
            sheetController: _sheetController,
          ),
        ],
      ),
    );
  }

  void _applyMapStyle() {
    if (_mapType == MapType.normal) {
      _mapController?.setMapStyle(AppColors.darkMapStyle);
    } else {
      _mapController?.setMapStyle(null);
    }
  }

  void _setMapGesturesBlocked(bool blocked) {
    final enabled = !blocked;
    if (_mapGesturesEnabled == enabled) return;
    setState(() => _mapGesturesEnabled = enabled);
    try {
      js.context.callMethod('setMapInteractionBlocked', [blocked]);
    } catch (_) {}
  }

  void _startNavigation() {
    _prevNavPos = null;
    _bearing = 0;
    ref.read(routeProvider.notifier).startNavigation();
    final watchId = js.context.callMethod('startLocationWatch', [
      js.JsFunction.withThis((_, dynamic lat, dynamic lng, dynamic accuracy) {
        ref.read(routeProvider.notifier).updatePosition(
              (lat as num).toDouble(),
              (lng as num).toDouble(),
            );
      }),
    ]);
    if (watchId != null) _locationWatchId = (watchId as num).toInt();
  }

  void _stopNavigation() {
    _stopLocationWatch();
    ref.read(routeProvider.notifier).stopNavigation();
  }

  void _stopLocationWatch() {
    if (_locationWatchId != null) {
      js.context.callMethod('stopLocationWatch', [_locationWatchId]);
      _locationWatchId = null;
    }
  }

  void _updateUserMarker(LatLng position) {
    if (_prevNavPos != null) {
      final d = _distanceMeters(_prevNavPos!, position);
      if (d > 3) {
        _bearing = _bearingBetween(_prevNavPos!, position);
      }
    }
    _prevNavPos = position;

    setState(() {
      _markers.removeWhere((m) => m.markerId.value == 'user_position');
      _markers.add(Marker(
        markerId: const MarkerId('user_position'),
        position: position,
        icon: _navArrow ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        rotation: _bearing,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        zIndex: 100,
      ));
    });
  }

  double _bearingBetween(LatLng a, LatLng b) {
    final lat1 = a.latitude * pi / 180;
    final lat2 = b.latitude * pi / 180;
    final dLng = (b.longitude - a.longitude) * pi / 180;
    final y = sin(dLng) * cos(lat2);
    final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLng);
    return (atan2(y, x) * 180 / pi + 360) % 360;
  }

  double _distanceMeters(LatLng a, LatLng b) {
    const r = 6371000.0;
    final lat1 = a.latitude * pi / 180;
    final lat2 = b.latitude * pi / 180;
    final dLat = (b.latitude - a.latitude) * pi / 180;
    final dLng = (b.longitude - a.longitude) * pi / 180;
    final h = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1) * cos(lat2) * sin(dLng / 2) * sin(dLng / 2);
    return r * 2 * atan2(sqrt(h), sqrt(1 - h));
  }

  void _removeUserMarker() {
    setState(
        () => _markers.removeWhere((m) => m.markerId.value == 'user_position'));
  }

  Future<void> _renderRoute(RoutePlan route) async {
    final newMarkers = <Marker>{};
    final stopPoints = <LatLng>[];

    for (int i = 0; i < route.stops.length; i++) {
      final stop = route.stops[i];
      final pos = LatLng(stop.lat, stop.lng);
      stopPoints.add(pos);
      newMarkers.add(Marker(
        markerId: MarkerId('stop_$i'),
        position: pos,
        icon: await _hueForType(stop.type),
        infoWindow: InfoWindow(title: stop.name, snippet: stop.description),
      ));
    }

    final roadPoints = await _mapsService.getRoutePolyline(route.stops);

    if (!mounted) return;
    setState(() {
      _markers
        ..removeWhere((m) => m.markerId.value != 'user_position')
        ..addAll(newMarkers);
      _polylines.clear();
      if (roadPoints.isNotEmpty) {
        _polylines.add(Polyline(
          polylineId: const PolylineId('route'),
          points: roadPoints,
          color: AppColors.primary,
          width: 6,
        ));
      }
    });

    if (stopPoints.length >= 2) {
      await Future.delayed(const Duration(milliseconds: 400));
      _mapController?.animateCamera(
        CameraUpdate.newLatLngBounds(_bounds(stopPoints), 80),
      );
    }
  }

  void _clearMap() {
    _stopNavigation();
    setState(() {
      _markers.clear();
      _polylines.clear();
    });
    final userPos = ref.read(routeProvider).userPosition;
    if (userPos != null) {
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(userPos, 13));
    } else {
      _moveToUserLocation();
    }
  }

  void _recenter() {
    final state = ref.read(routeProvider);
    if (state.isNavigating && state.userPosition != null) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(state.userPosition!, 16),
      );
      return;
    }
    final route = state.currentRoute;
    if (route == null) return;
    final points = route.stops.map((s) => LatLng(s.lat, s.lng)).toList();
    if (points.length >= 2) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngBounds(_bounds(points), 80),
      );
    }
  }

  LatLngBounds _bounds(List<LatLng> pts) {
    var minLat = pts.first.latitude, maxLat = pts.first.latitude;
    var minLng = pts.first.longitude, maxLng = pts.first.longitude;
    for (final p in pts) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    const buf = 0.05;
    return LatLngBounds(
      southwest: LatLng(minLat - buf, minLng - buf),
      northeast: LatLng(maxLat + buf, maxLng + buf),
    );
  }

  Future<BitmapDescriptor> _arrowIcon() async {
    const size = 48.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, size, size));

    final path = Path()
      ..moveTo(size / 2, 4)
      ..lineTo(size - 10, size - 8)
      ..lineTo(size / 2, size - 16)
      ..lineTo(10, size - 8)
      ..close();

    // Shadow
    canvas.drawPath(
      path.shift(const Offset(1, 2)),
      Paint()..color = Colors.black.withOpacity(0.25),
    );
    // Fill
    canvas.drawPath(path, Paint()..color = const Color(0xFF4285F4));
    // White border
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    final image =
        await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  Future<BitmapDescriptor> _blueDotIcon() async {
    const size = 28.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Shadow
    canvas.drawCircle(
      const Offset(size / 2, size / 2 + 1),
      size / 2 - 3,
      Paint()..color = Colors.black.withOpacity(0.18),
    );
    // White border
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 3,
      Paint()..color = Colors.white,
    );
    // Blue dot
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 6,
      Paint()..color = const Color(0xFF4285F4),
    );

    final image =
        await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  Future<BitmapDescriptor> _hueForType(StopType type) async {
    final hue = switch (type) {
      StopType.start => BitmapDescriptor.hueAzure,
      StopType.end => BitmapDescriptor.hueRed,
      StopType.food => BitmapDescriptor.hueGreen,
      StopType.fuel => BitmapDescriptor.hueOrange,
      StopType.attraction => BitmapDescriptor.hueViolet,
      StopType.rest => BitmapDescriptor.hueCyan,
    };
    return BitmapDescriptor.defaultMarkerWithHue(hue);
  }
}

// ── Auth ─────────────────────────────────────────────────────────────────────

class _AuthButton extends ConsumerWidget {
  const _AuthButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateProvider);

    void showSignOutDialog(User user) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            user.displayName ?? 'Signed in',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          content: Text(
            user.email ?? '',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: AppColors.textDim)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                ref.read(authServiceProvider).signOut();
              },
              child: const Text('Sign out',
                  style: TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
    }

    return authAsync.when(
      loading: () => const SizedBox(
        width: 36,
        height: 36,
        child: Padding(
          padding: EdgeInsets.all(9),
          child: CircularProgressIndicator(
              strokeWidth: 2, color: AppColors.primaryLight),
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (user) => user == null
          ? _SignInButton(
              onTap: () async {
                try {
                  await ref.read(authServiceProvider).signInWithGoogle();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Sign-in failed: $e'),
                        backgroundColor: Colors.red.shade800,
                        duration: const Duration(seconds: 6),
                      ),
                    );
                  }
                }
              })
          : _AvatarButton(
              photoUrl: user.photoURL,
              displayName: user.displayName,
              email: user.email,
              onTap: () => showSignOutDialog(user),
            ),
    );
  }
}

class _SignInButton extends StatelessWidget {
  final VoidCallback onTap;
  const _SignInButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Sign in with Google',
      onTap: onTap,
      child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.5),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              shaderCallback: (b) => const LinearGradient(
                colors: [Color(0xFF4285F4), Color(0xFF34A853)],
              ).createShader(b),
              child: const Text('G',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: Colors.white)),
            ),
            const SizedBox(width: 6),
            const Text('Sign in',
                style: TextStyle(
                    color: AppColors.primaryLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.8, 0.8));
  }
}

class _AvatarButton extends StatelessWidget {
  final String? photoUrl;
  final String? displayName;
  final String? email;
  final VoidCallback onTap;
  const _AvatarButton(
      {this.photoUrl, this.displayName, this.email, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final initial = (displayName?.isNotEmpty == true
            ? displayName![0]
            : email?.isNotEmpty == true
                ? email![0]
                : '?')
        .toUpperCase();

    return Semantics(
      button: true,
      label: 'Account menu for ${displayName ?? email ?? 'signed-in user'}',
      onTap: onTap,
      child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 1.5),
          color: AppColors.primaryDeep,
          image: photoUrl != null
              ? DecorationImage(
                  image: NetworkImage(photoUrl!), fit: BoxFit.cover)
              : null,
          boxShadow: [
            BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: photoUrl == null
            ? Center(
                child: Text(initial,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14)),
              )
            : null,
      ),
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.8, 0.8));
  }
}

class _ItineraryButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ItineraryButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open itinerary planner',
      onTap: onTap,
      child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.5),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 2))
          ],
        ),
        child: const Icon(Icons.calendar_month_rounded,
            size: 18, color: Color(0xFFBBB3FF)),
      ),
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.8, 0.8));
  }
}

class _LayersButton extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;
  const _LayersButton({required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: active ? 'Hide map type options' : 'Show map type options',
      onTap: onTap,
      child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [AppColors.primaryGlow, AppColors.primary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight)
              : null,
          color: active ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: active ? AppColors.primary : AppColors.border, width: 0.5),
          boxShadow: [
            BoxShadow(
                color: active
                    ? AppColors.primary.withOpacity(0.4)
                    : Colors.black.withOpacity(0.4),
                blurRadius: active ? 16 : 12,
                offset: const Offset(0, 3))
          ],
        ),
        child: Icon(Icons.layers_rounded,
            size: 18,
            color: active ? Colors.white : AppColors.primaryLight),
      ),
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.8, 0.8));
  }
}

class _MapTypePanel extends StatelessWidget {
  final MapType current;
  final bool trafficEnabled;
  final void Function(MapType) onSelect;
  final VoidCallback onTrafficToggle;
  const _MapTypePanel({
    required this.current,
    required this.trafficEnabled,
    required this.onSelect,
    required this.onTrafficToggle,
  });

  static const _types = [
    (
      MapType.normal,
      'Default',
      Icons.map_outlined,
      Color(0xFF4CAF50),
      Color(0xFFE8F5E9)
    ),
    (
      MapType.satellite,
      'Satellite',
      Icons.satellite_alt_rounded,
      Color(0xFF1565C0),
      Color(0xFF0D1B2A)
    ),
    (
      MapType.terrain,
      'Terrain',
      Icons.terrain_rounded,
      Color(0xFF6D4C41),
      Color(0xFFEFEBE9)
    ),
    (
      MapType.hybrid,
      'Hybrid',
      Icons.layers_rounded,
      Color(0xFF283593),
      Color(0xFF1A237E)
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 0.5),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 30,
              offset: const Offset(0, 8))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 2, bottom: 10),
            child: Text('Map type',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDim,
                    letterSpacing: 0.4)),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: _types.asMap().entries.map((entry) {
              final t = entry.value;
              final isSelected = current == t.$1;
              return Semantics(
                button: true,
                selected: isSelected,
                label: 'Show ${t.$2} map',
                onTap: () => onSelect(t.$1),
                child: GestureDetector(
                onTap: () => onSelect(t.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 72,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Preview thumbnail
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(10)),
                        child: Container(
                          height: 52,
                          color: t.$5,
                          child: Stack(
                            children: [
                              if (t.$1 == MapType.normal) ...[
                                Positioned(
                                    left: 8,
                                    top: 10,
                                    child: Container(
                                        width: 56,
                                        height: 3,
                                        color: Colors.white.withOpacity(0.7),
                                        margin:
                                            const EdgeInsets.only(bottom: 6))),
                                Positioned(
                                    left: 8,
                                    top: 20,
                                    child: Container(
                                        width: 40,
                                        height: 3,
                                        color: Colors.white.withOpacity(0.5))),
                                Positioned(
                                    left: 8,
                                    top: 30,
                                    child: Container(
                                        width: 50,
                                        height: 3,
                                        color: Colors.white.withOpacity(0.7))),
                              ] else if (t.$1 == MapType.satellite ||
                                  t.$1 == MapType.hybrid) ...[
                                Positioned(
                                    left: 4,
                                    top: 4,
                                    child: Container(
                                        width: 20,
                                        height: 16,
                                        decoration: BoxDecoration(
                                            color: Colors.green.shade900
                                                .withOpacity(0.6),
                                            borderRadius:
                                                BorderRadius.circular(3)))),
                                Positioned(
                                    right: 4,
                                    top: 4,
                                    child: Container(
                                        width: 28,
                                        height: 24,
                                        decoration: BoxDecoration(
                                            color: Colors.green.shade800
                                                .withOpacity(0.5),
                                            borderRadius:
                                                BorderRadius.circular(3)))),
                                Positioned(
                                    left: 4,
                                    bottom: 4,
                                    child: Container(
                                        width: 40,
                                        height: 18,
                                        decoration: BoxDecoration(
                                            color: Colors.blue.shade900
                                                .withOpacity(0.5),
                                            borderRadius:
                                                BorderRadius.circular(3)))),
                                if (t.$1 == MapType.hybrid) ...[
                                  Positioned(
                                      left: 10,
                                      top: 14,
                                      child: Container(
                                          width: 52,
                                          height: 2,
                                          color:
                                              Colors.yellow.withOpacity(0.8))),
                                  Positioned(
                                      left: 10,
                                      top: 24,
                                      child: Container(
                                          width: 36,
                                          height: 2,
                                          color:
                                              Colors.yellow.withOpacity(0.6))),
                                ],
                              ] else ...[
                                Positioned(
                                    left: 0,
                                    bottom: 0,
                                    child: Container(
                                        width: 72,
                                        height: 24,
                                        color: Colors.brown.shade200
                                            .withOpacity(0.5))),
                                Positioned(
                                    left: 8,
                                    top: 8,
                                    child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                            color: Colors.brown.shade400
                                                .withOpacity(0.4),
                                            shape: BoxShape.circle))),
                                Positioned(
                                    right: 8,
                                    top: 4,
                                    child: Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                            color: Colors.brown.shade300
                                                .withOpacity(0.4),
                                            shape: BoxShape.circle))),
                              ],
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: t.$4.withOpacity(0.85),
                                    shape: BoxShape.circle,
                                  ),
                                  child:
                                      Icon(t.$3, size: 14, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Label
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryDeep
                              : AppColors.card,
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(10)),
                        ),
                        child: Text(
                          t.$2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected
                                ? AppColors.primaryLight
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
                    .animate(delay: (entry.key * 55).ms)
                    .fadeIn(duration: 250.ms)
                    .scale(
                        begin: const Offset(0.85, 0.85),
                        curve: Curves.easeOutBack),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Divider(height: 1, thickness: 0.5, color: AppColors.divider),
          const SizedBox(height: 8),
          Semantics(
            button: true,
            toggled: trafficEnabled,
            label: 'Traffic overlay',
            onTap: onTrafficToggle,
            child: GestureDetector(
            onTap: onTrafficToggle,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: trafficEnabled
                        ? const Color(0xFFB71C1C).withOpacity(0.2)
                        : AppColors.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: trafficEnabled
                          ? const Color(0xFFE53935)
                          : AppColors.border,
                    ),
                  ),
                  child: Icon(
                    Icons.traffic_rounded,
                    size: 14,
                    color: trafficEnabled
                        ? const Color(0xFFE53935)
                        : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Traffic',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: trafficEnabled
                        ? AppColors.text
                        : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 16),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 36,
                  height: 20,
                  decoration: BoxDecoration(
                    color: trafficEnabled
                        ? const Color(0xFFE53935)
                        : AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    alignment: trafficEnabled
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: 16,
                      height: 16,
                      margin: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'AIMaps',
      header: true,
      child: ExcludeSemantics(
      child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 16,
              offset: const Offset(0, 3)),
          BoxShadow(
              color: AppColors.primary.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 0)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShaderMask(
            shaderCallback: (b) => const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryLight],
            ).createShader(b),
            child: const Icon(Icons.route_rounded, color: Colors.white, size: 17),
          ),
          const SizedBox(width: 7),
          ShaderMask(
            shaderCallback: (b) => const LinearGradient(
              colors: [Colors.white, AppColors.primaryLight],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ).createShader(b),
            child: const Text('AIMaps',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Colors.white)),
          ),
          const SizedBox(width: 5),
          Icon(Icons.auto_awesome_rounded,
                  size: 11, color: AppColors.primaryLight.withOpacity(0.75))
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .fadeIn(duration: 1400.ms)
              .then()
              .fadeOut(duration: 1400.ms),
        ],
      ),
      ),
      ),
    );
  }
}

class _RecenterButton extends StatelessWidget {
  final VoidCallback onTap;
  const _RecenterButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Recenter map',
      onTap: onTap,
      child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.5),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 2))
          ],
        ),
        child: const Icon(Icons.center_focus_strong_rounded,
            size: 18, color: AppColors.primaryLight),
      ),
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.8, 0.8));
  }
}

class _NavButton extends StatefulWidget {
  final bool isNavigating;
  final VoidCallback onTap;
  const _NavButton({required this.isNavigating, required this.onTap});

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final activeColor =
        widget.isNavigating ? const Color(0xFFE53935) : const Color(0xFF1B6B3A);

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: widget.isNavigating ? 'Stop navigation' : 'Start navigation',
      onTap: widget.onTap,
      child: GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            gradient: widget.isNavigating
                ? const LinearGradient(
                    colors: [Color(0xFFC62828), Color(0xFFE53935)])
                : const LinearGradient(
                    colors: [Color(0xFF1B6B3A), Color(0xFF2E7D52)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: activeColor.withOpacity(_pressed ? 0.25 : 0.45),
                blurRadius: _pressed ? 10 : 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                  widget.isNavigating
                      ? Icons.stop_rounded
                      : Icons.navigation_rounded,
                  color: Colors.white,
                  size: 20),
              const SizedBox(width: 10),
              Text(
                widget.isNavigating ? 'Stop Navigation' : 'Start Navigation',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: 0.3),
              ),
            ],
          ),
        )
            .animate(
              key: ValueKey(widget.isNavigating),
              onPlay: widget.isNavigating ? (c) => c.repeat(reverse: true) : null,
            )
            .shimmer(
              duration: 1800.ms,
              delay: widget.isNavigating ? 0.ms : 99999.ms,
              color: Colors.white.withOpacity(0.18),
            ),
      ),
      ),
    );
  }
}
