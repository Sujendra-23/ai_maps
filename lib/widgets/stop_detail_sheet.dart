import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js' as js;
import '../models/stop.dart';
import '../theme.dart';

class StopDetailSheet extends StatefulWidget {
  final Stop stop;
  const StopDetailSheet({super.key, required this.stop});

  static void show(BuildContext context, Stop stop) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (_) => StopDetailSheet(stop: stop),
    );
  }

  @override
  State<StopDetailSheet> createState() => _StopDetailSheetState();
}

class _StopDetailSheetState extends State<StopDetailSheet> {
  String? _photoUrl;
  bool _photoLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  void _loadPhoto() {
    try {
      js.context.callMethod('getPlacePhoto', [
        widget.stop.name,
        js.JsFunction.withThis((_, dynamic url) {
          if (!mounted) return;
          setState(() {
            _photoUrl = url as String?;
            _photoLoading = false;
          });
        }),
      ]);
    } catch (_) {
      if (mounted) setState(() => _photoLoading = false);
    }
  }

  void _openInMaps() {
    js.context.callMethod('open', [
      'https://www.google.com/maps/search/?api=1&query=${widget.stop.lat},${widget.stop.lng}',
      '_blank',
    ]);
  }

  Stop get stop => widget.stop;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 60, 12, 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border, width: 0.5),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 50,
              offset: const Offset(0, 10)),
          BoxShadow(
              color: stop.color.withOpacity(0.08),
              blurRadius: 40,
              offset: Offset.zero),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Image / hero header
            Stack(
              children: [
                _HeroImage(
                  photoUrl: _photoUrl,
                  isLoading: _photoLoading,
                  stop: stop,
                ),
                // Bottom gradient fade into sheet
                Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: Container(
                    height: 90,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [AppColors.surface, Colors.transparent],
                      ),
                    ),
                  ),
                ),
                // Close button
                Positioned(
                  top: 12, right: 12,
                  child: _CloseButton(onTap: () => Navigator.of(context).pop())
                      .animate(delay: 200.ms)
                      .fadeIn(duration: 250.ms)
                      .scale(begin: const Offset(0.7, 0.7), curve: Curves.easeOutBack),
                ),
                // Type badge overlay
                Positioned(
                  bottom: 14, left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [stop.color, stop.color.withOpacity(0.75)]),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                            color: stop.color.withOpacity(0.45),
                            blurRadius: 10,
                            offset: const Offset(0, 3)),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(stop.icon, size: 12, color: Colors.white),
                        const SizedBox(width: 5),
                        Text(stop.label.toUpperCase(),
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.5)),
                      ],
                    ),
                  )
                      .animate(delay: 150.ms)
                      .fadeIn(duration: 300.ms)
                      .slideX(begin: -0.1, curve: Curves.easeOutCubic),
                ),
              ],
            ).animate().fadeIn(duration: 300.ms),

            // Info body
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: [stop.color, stop.color.withOpacity(0.7)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                                color: stop.color.withOpacity(0.4),
                                blurRadius: 14,
                                offset: const Offset(0, 4))
                          ],
                        ),
                        child: Icon(stop.icon, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(stop.name,
                                style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.text,
                                    height: 1.2)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.location_on_rounded,
                                    size: 13, color: AppColors.textDim),
                                const SizedBox(width: 3),
                                Text(
                                  '${stop.lat.toStringAsFixed(4)}, ${stop.lng.toStringAsFixed(4)}',
                                  style: const TextStyle(
                                      fontSize: 12, color: AppColors.textDim),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                      .animate(delay: 100.ms)
                      .fadeIn(duration: 320.ms)
                      .slideY(begin: 0.15, curve: Curves.easeOutCubic),

                  const SizedBox(height: 16),

                  // Description card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border, width: 0.5),
                    ),
                    child: Text(
                      stop.description.isNotEmpty
                          ? stop.description
                          : _defaultDescription(stop),
                      style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                          height: 1.6),
                    ),
                  )
                      .animate(delay: 180.ms)
                      .fadeIn(duration: 320.ms)
                      .slideY(begin: 0.1, curve: Curves.easeOutCubic),

                  // Detour badge
                  if (stop.detour != null && stop.detour != 'None') ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade900.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.orange.shade700.withOpacity(0.35)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.alt_route_rounded,
                              size: 15, color: Colors.orange.shade400),
                          const SizedBox(width: 7),
                          Text(stop.detour!,
                              style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.orange.shade300,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )
                        .animate(delay: 230.ms)
                        .fadeIn(duration: 300.ms)
                        .slideX(begin: -0.08, curve: Curves.easeOutCubic),
                  ],

                  const SizedBox(height: 20),
                  _OpenMapsButton(onTap: _openInMaps, stop: stop)
                      .animate(delay: 280.ms)
                      .fadeIn(duration: 350.ms)
                      .slideY(begin: 0.2, curve: Curves.easeOutBack),
                ],
              ),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 300.ms)
        .scale(
            begin: const Offset(0.94, 0.94),
            end: const Offset(1, 1),
            curve: Curves.easeOutCubic)
        .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic);
  }

  String _defaultDescription(Stop stop) {
    return switch (stop.type) {
      _ when stop.label == 'start' => 'Your trip begins here.',
      _ when stop.label == 'end'   => 'Your destination.',
      _ when stop.label == 'food'  => 'A great spot to grab a bite on the road.',
      _ when stop.label == 'fuel'  => 'Fuel up and stretch your legs.',
      _ when stop.label == 'attraction' => 'Worth a stop for the view or experience.',
      _ => 'A recommended stop along your route.',
    };
  }
}

// ── Hero image with Places photo + gradient fallback ─────────────────────────

class _HeroImage extends StatefulWidget {
  final String? photoUrl;
  final bool isLoading;
  final Stop stop;

  const _HeroImage({
    required this.photoUrl,
    required this.isLoading,
    required this.stop,
  });

  @override
  State<_HeroImage> createState() => _HeroImageState();
}

class _HeroImageState extends State<_HeroImage> {
  bool _imgError = false;

  @override
  void didUpdateWidget(_HeroImage old) {
    super.didUpdateWidget(old);
    if (old.photoUrl != widget.photoUrl) _imgError = false;
  }

  @override
  Widget build(BuildContext context) {
    // Loading shimmer
    if (widget.isLoading) {
      return Container(height: 220, color: AppColors.card)
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .shimmer(duration: 1200.ms, color: AppColors.border.withOpacity(0.5));
    }

    // Try Places photo
    if (widget.photoUrl != null && !_imgError) {
      return Image.network(
        widget.photoUrl!,
        height: 220,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _imgError = true);
          });
          return _GradientPlaceholder(stop: widget.stop);
        },
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Container(
            height: 220,
            color: AppColors.card,
            child: Center(
              child: CircularProgressIndicator(
                value: progress.expectedTotalBytes != null
                    ? progress.cumulativeBytesLoaded /
                        progress.expectedTotalBytes!
                    : null,
                strokeWidth: 2,
                color: widget.stop.color,
              ),
            ),
          );
        },
      );
    }

    // Styled fallback — looks intentional, not broken
    return _GradientPlaceholder(stop: widget.stop);
  }
}

class _GradientPlaceholder extends StatelessWidget {
  final Stop stop;
  const _GradientPlaceholder({required this.stop});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            stop.color.withOpacity(0.35),
            AppColors.card,
            AppColors.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          // Large faint icon in background
          Positioned(
            right: -20,
            top: -20,
            child: Icon(stop.icon, size: 160,
                color: stop.color.withOpacity(0.08)),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [stop.color, stop.color.withOpacity(0.6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: stop.color.withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 6)),
                    ],
                  ),
                  child: Icon(stop.icon, size: 32, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  stop.label.toUpperCase(),
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: stop.color.withOpacity(0.8),
                      letterSpacing: 2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Reusable buttons ─────────────────────────────────────────────────────────

class _CloseButton extends StatefulWidget {
  final VoidCallback onTap;
  const _CloseButton({required this.onTap});

  @override
  State<_CloseButton> createState() => _CloseButtonState();
}

class _CloseButtonState extends State<_CloseButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.card.withOpacity(0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: const Icon(Icons.close_rounded,
              color: AppColors.textMuted, size: 18),
        ),
      ),
    );
  }
}

class _OpenMapsButton extends StatefulWidget {
  final VoidCallback onTap;
  final Stop stop;
  const _OpenMapsButton({required this.onTap, required this.stop});

  @override
  State<_OpenMapsButton> createState() => _OpenMapsButtonState();
}

class _OpenMapsButtonState extends State<_OpenMapsButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [widget.stop.color, widget.stop.color.withOpacity(0.75)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: widget.stop.color.withOpacity(_pressed ? 0.2 : 0.4),
                  blurRadius: _pressed ? 8 : 20,
                  offset: const Offset(0, 5))
            ],
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.open_in_new_rounded, color: Colors.white, size: 17),
              SizedBox(width: 8),
              Text('Open in Google Maps',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15)),
            ],
          ),
        ),
      ),
    );
  }
}
