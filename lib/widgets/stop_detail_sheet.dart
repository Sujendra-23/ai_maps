import 'dart:async';
import 'dart:convert';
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
    // Block the Google Maps platform view so scrolling inside the sheet
    // doesn't also scroll the map underneath.
    try { js.context.callMethod('setMapInteractionBlocked', [true]); } catch (_) {}

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (_) => StopDetailSheet(stop: stop),
    ).whenComplete(() {
      try { js.context.callMethod('setMapInteractionBlocked', [false]); } catch (_) {}
    });
  }

  @override
  State<StopDetailSheet> createState() => _StopDetailSheetState();
}

class _StopDetailSheetState extends State<StopDetailSheet> {
  List<String> _photoUrls = [];
  bool _photoLoading = true;
  bool _placesApiAvailable = true;
  String? _address;
  double? _rating;
  int? _ratingCount;
  bool? _isOpen;
  String? _phone;
  List<String>? _weekdayHours;
  String? _website;
  String? _editorialSummary;
  String? _priceLevel;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    final completer = Completer<String?>();
    try {
      js.context.callMethod('getPlaceDetails', [
        widget.stop.name,
        widget.stop.lat,
        widget.stop.lng,
        js.JsFunction.withThis((_, dynamic raw) {
          if (!completer.isCompleted) completer.complete(raw as String?);
        }),
      ]);
    } catch (_) {
      if (!completer.isCompleted) completer.complete(null);
    }

    final result = await completer.future
        .timeout(const Duration(seconds: 7), onTimeout: () => null);

    if (!mounted) return;
    if (result == null) {
      setState(() { _photoLoading = false; _placesApiAvailable = false; });
      return;
    }
    try {
      final map = json.decode(result) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _photoUrls       = (map['photoUrls'] as List<dynamic>?)?.cast<String>() ??
                           (map['photoUrl'] != null ? [map['photoUrl'] as String] : []);
        _address         = map['address'] as String?;
        _rating          = (map['rating'] as num?)?.toDouble();
        _ratingCount     = (map['userRatingsTotal'] as num?)?.toInt();
        _isOpen          = map['isOpen'] as bool?;
        _phone           = map['phone'] as String?;
        _weekdayHours    = (map['weekdayHours'] as List<dynamic>?)?.cast<String>();
        _website         = map['website'] as String?;
        _editorialSummary = map['editorialSummary'] as String?;
        _priceLevel      = map['priceLevel'] as String?;
        _photoLoading    = false;
      });
    } catch (e) {
      debugPrint('loadDetails parse error: $e');
      if (mounted) setState(() => _photoLoading = false);
    }
  }

  void _openInMaps() {
    js.context.callMethod('open', [
      'https://www.google.com/maps/search/?api=1&query=${widget.stop.lat},${widget.stop.lng}',
      '_blank',
    ]);
  }

  void _openWebsite() {
    if (_website != null) {
      js.context.callMethod('open', [_website!, '_blank']);
    }
  }

  Stop get stop => widget.stop;

  static const double _heroHeight = 220.0;

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final bodyMaxH = (screenH * 0.88) - _heroHeight - 60 - 24;

    // Listener absorbs PointerScrollEvents so they are claimed by Flutter's
    // widget tree and never forwarded to the Google Maps platform view.
    return Listener(
      onPointerSignal: (_) {},
      child: _buildCard(bodyMaxH),
    )
        .animate()
        .fadeIn(duration: 300.ms)
        .scale(
            begin: const Offset(0.94, 0.94),
            end: const Offset(1, 1),
            curve: Curves.easeOutCubic)
        .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _buildCard(double bodyMaxH) {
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
            // ── Photo carousel (fixed, not scrollable vertically) ───────
            _PhotoCarousel(
              photoUrls: _photoUrls,
              isLoading: _photoLoading,
              stop: stop,
              onClose: () => Navigator.of(context).pop(),
            ),

            // ── Scrollable body ──────────────────────────────────────────
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: bodyMaxH),
              child: ScrollConfiguration(
                // AlwaysScrollable ensures the scroll view "claims" pointer
                // signal events even when content is shorter than the view,
                // preventing them from leaking to the map platform view.
                behavior: ScrollConfiguration.of(context).copyWith(
                  physics: const AlwaysScrollableScrollPhysics(),
                ),
                child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name + meta row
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
                              const SizedBox(height: 5),
                              if (_address != null) ...[
                                Row(children: [
                                  const Icon(Icons.location_on_rounded,
                                      size: 13, color: AppColors.textDim),
                                  const SizedBox(width: 3),
                                  Expanded(
                                    child: Text(_address!,
                                        style: const TextStyle(
                                            fontSize: 12, color: AppColors.textDim),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis),
                                  ),
                                ]),
                              ] else ...[
                                Row(children: [
                                  const Icon(Icons.location_on_rounded,
                                      size: 13, color: AppColors.textDim),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${stop.lat.toStringAsFixed(4)}, ${stop.lng.toStringAsFixed(4)}',
                                    style: const TextStyle(
                                        fontSize: 12, color: AppColors.textDim),
                                  ),
                                ]),
                                if (!_placesApiAvailable && !_photoLoading) ...[
                                  const SizedBox(height: 4),
                                  Row(children: [
                                    Icon(Icons.info_outline_rounded,
                                        size: 11, color: Colors.amber.shade700),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        'Enable Places API (New) in GCP for photos & ratings',
                                        style: TextStyle(
                                            fontSize: 10, color: Colors.amber.shade700),
                                        maxLines: 2,
                                      ),
                                    ),
                                  ]),
                                ],
                              ],
                              if (_rating != null) ...[
                                const SizedBox(height: 6),
                                Row(children: [
                                  Semantics(
                                    label: 'Rated ${_rating!.toStringAsFixed(1)} out of 5 stars'
                                        '${_ratingCount != null ? ' from $_ratingCount reviews' : ''}',
                                    excludeSemantics: true,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // Star rating bar
                                        ...List.generate(5, (i) {
                                          final filled = i < _rating!.floor();
                                          final half = !filled && i < _rating!;
                                          return Icon(
                                            half ? Icons.star_half_rounded : Icons.star_rounded,
                                            size: 14,
                                            color: filled || half
                                                ? Colors.amber.shade400
                                                : AppColors.border,
                                          );
                                        }),
                                        const SizedBox(width: 5),
                                        Text(_rating!.toStringAsFixed(1),
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.amber.shade300,
                                                fontWeight: FontWeight.w700)),
                                        if (_ratingCount != null) ...[
                                          const SizedBox(width: 4),
                                          Text('(${_ratingCount!})',
                                              style: const TextStyle(
                                                  fontSize: 11, color: AppColors.textDim)),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (_priceLevel != null) ...[
                                    const SizedBox(width: 10),
                                    Text(_priceLevelLabel(_priceLevel!),
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted,
                                            fontWeight: FontWeight.w600)),
                                  ],
                                  if (_isOpen != null) ...[
                                    const SizedBox(width: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _isOpen!
                                            ? Colors.green.shade900.withOpacity(0.4)
                                            : Colors.red.shade900.withOpacity(0.3),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: _isOpen!
                                              ? Colors.green.shade700.withOpacity(0.5)
                                              : Colors.red.shade700.withOpacity(0.4),
                                        ),
                                      ),
                                      child: Text(
                                        _isOpen! ? 'Open' : 'Closed',
                                        style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: _isOpen!
                                                ? Colors.green.shade300
                                                : Colors.red.shade300),
                                      ),
                                    ),
                                  ],
                                ]),
                              ],
                              if (_phone != null) ...[
                                const SizedBox(height: 5),
                                Row(children: [
                                  const Icon(Icons.phone_rounded,
                                      size: 12, color: AppColors.textDim),
                                  const SizedBox(width: 4),
                                  Text(_phone!,
                                      style: const TextStyle(
                                          fontSize: 12, color: AppColors.textDim)),
                                ]),
                              ],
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_editorialSummary != null) ...[
                            Text(_editorialSummary!,
                                style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.text,
                                    height: 1.6)),
                            if (stop.description.isNotEmpty &&
                                stop.description != _editorialSummary) ...[
                              Divider(
                                  height: 20,
                                  thickness: 0.5,
                                  color: AppColors.divider),
                            ],
                          ],
                          if (_editorialSummary == null ||
                              stop.description != _editorialSummary)
                            Text(
                              stop.description.isNotEmpty
                                  ? stop.description
                                  : _defaultDescription(stop),
                              style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textMuted,
                                  height: 1.6),
                            ),
                        ],
                      ),
                    )
                        .animate(delay: 160.ms)
                        .fadeIn(duration: 320.ms)
                        .slideY(begin: 0.1, curve: Curves.easeOutCubic),

                    // Opening hours
                    if (_weekdayHours != null) ...[
                      const SizedBox(height: 12),
                      _HoursSection(weekdayHours: _weekdayHours!)
                          .animate(delay: 200.ms)
                          .fadeIn(duration: 320.ms)
                          .slideY(begin: 0.1, curve: Curves.easeOutCubic),
                    ],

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
                          .animate(delay: 240.ms)
                          .fadeIn(duration: 300.ms)
                          .slideX(begin: -0.08, curve: Curves.easeOutCubic),
                    ],

                    // Website button
                    if (_website != null) ...[
                      const SizedBox(height: 10),
                      _WebsiteButton(website: _website!, onTap: _openWebsite, stop: stop)
                          .animate(delay: 260.ms)
                          .fadeIn(duration: 300.ms)
                          .slideY(begin: 0.1, curve: Curves.easeOutCubic),
                    ],

                    const SizedBox(height: 20),
                    _OpenMapsButton(onTap: _openInMaps, stop: stop)
                        .animate(delay: 300.ms)
                        .fadeIn(duration: 350.ms)
                        .slideY(begin: 0.2, curve: Curves.easeOutBack),
                  ],
                ),
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }

  String _priceLevelLabel(String level) {
    return switch (level) {
      'FREE'          => 'Free',
      'INEXPENSIVE'   => '\$',
      'MODERATE'      => '\$\$',
      'EXPENSIVE'     => '\$\$\$',
      'VERY_EXPENSIVE'=> '\$\$\$\$',
      _               => '',
    };
  }

  String _defaultDescription(Stop stop) {
    return switch (stop.type) {
      _ when stop.label == 'start'      => 'Your trip begins here.',
      _ when stop.label == 'end'        => 'Your destination.',
      _ when stop.label == 'food'       => 'A great spot to grab a bite on the road.',
      _ when stop.label == 'fuel'       => 'Fuel up and stretch your legs.',
      _ when stop.label == 'attraction' => 'Worth a stop for the view or experience.',
      _                                 => 'A recommended stop along your route.',
    };
  }
}

// ── Photo carousel ───────────────────────────────────────────────────────────

class _PhotoCarousel extends StatefulWidget {
  final List<String> photoUrls;
  final bool isLoading;
  final Stop stop;
  final VoidCallback onClose;

  const _PhotoCarousel({
    required this.photoUrls,
    required this.isLoading,
    required this.stop,
    required this.onClose,
  });

  @override
  State<_PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<_PhotoCarousel> {
  final _pageCtrl = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasPhotos = widget.photoUrls.isNotEmpty;

    return SizedBox(
      height: 220,
      child: Stack(
        children: [
          // ── Image area ────────────────────────────────────────────────
          if (widget.isLoading)
            Container(color: AppColors.card)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .shimmer(duration: 1200.ms, color: AppColors.border.withOpacity(0.5))
          else if (hasPhotos)
            Semantics(
              label: 'Photo ${_page + 1} of ${widget.photoUrls.length} of ${widget.stop.name}',
              image: true,
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: widget.photoUrls.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => ExcludeSemantics(
                  child: _NetImg(
                    url: widget.photoUrls[i],
                    stop: widget.stop,
                  ),
                ),
              ),
            )
          else
            Semantics(
              label: 'No photo available for ${widget.stop.name}',
              child: ExcludeSemantics(
                child: _GradientPlaceholder(stop: widget.stop),
              ),
            ),

          // Bottom gradient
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

          // Page dots (only if > 1 photo)
          if (hasPhotos && widget.photoUrls.length > 1)
            Positioned(
              bottom: 18, left: 0, right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(widget.photoUrls.length, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.white
                          : Colors.white.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),

          // Close button
          Positioned(
            top: 12, right: 12,
            child: _CloseButton(onTap: widget.onClose)
                .animate(delay: 200.ms)
                .fadeIn(duration: 250.ms)
                .scale(begin: const Offset(0.7, 0.7), curve: Curves.easeOutBack),
          ),

          // Type badge
          Positioned(
            bottom: 14, left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [widget.stop.color, widget.stop.color.withOpacity(0.75)]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: widget.stop.color.withOpacity(0.45),
                      blurRadius: 10,
                      offset: const Offset(0, 3)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(widget.stop.icon, size: 12, color: Colors.white),
                  const SizedBox(width: 5),
                  Text(widget.stop.label.toUpperCase(),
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

          // Photo count chip (top-left when > 1 photo)
          if (hasPhotos && widget.photoUrls.length > 1)
            Positioned(
              top: 12, left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.photo_library_rounded,
                        size: 11, color: Colors.white70),
                    const SizedBox(width: 4),
                    Text('${_page + 1}/${widget.photoUrls.length}',
                        style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ).animate(delay: 200.ms).fadeIn(duration: 250.ms),
            ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

class _NetImg extends StatefulWidget {
  final String url;
  final Stop stop;
  const _NetImg({required this.url, required this.stop});

  @override
  State<_NetImg> createState() => _NetImgState();
}

class _NetImgState extends State<_NetImg> {
  bool _err = false;

  @override
  Widget build(BuildContext context) {
    if (_err) return _GradientPlaceholder(stop: widget.stop);
    return Image.network(
      widget.url,
      height: 220,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _err = true);
        });
        return _GradientPlaceholder(stop: widget.stop);
      },
      loadingBuilder: (_, child, prog) {
        if (prog == null) return child;
        return Container(
          height: 220, color: AppColors.card,
          child: Center(
            child: CircularProgressIndicator(
              value: prog.expectedTotalBytes != null
                  ? prog.cumulativeBytesLoaded / prog.expectedTotalBytes!
                  : null,
              strokeWidth: 2,
              color: widget.stop.color,
            ),
          ),
        );
      },
    );
  }
}

// ── Opening hours section ─────────────────────────────────────────────────────

class _HoursSection extends StatefulWidget {
  final List<String> weekdayHours;
  const _HoursSection({required this.weekdayHours});

  @override
  State<_HoursSection> createState() => _HoursSectionState();
}

class _HoursSectionState extends State<_HoursSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    // weekdayDescriptions is Monday=0 … Sunday=6
    final todayIndex = DateTime.now().weekday - 1; // weekday: Mon=1…Sun=7
    final todayText = widget.weekdayHours.isNotEmpty && todayIndex < widget.weekdayHours.length
        ? widget.weekdayHours[todayIndex]
        : null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          // Header row — tap to expand/collapse
          Semantics(
            button: true,
            expanded: _expanded,
            label: 'Opening hours',
            onTap: () => setState(() => _expanded = !_expanded),
            child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.schedule_rounded,
                      size: 15, color: AppColors.textDim),
                  const SizedBox(width: 8),
                  const Text('Opening Hours',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text)),
                  const Spacer(),
                  if (todayText != null && !_expanded)
                    Flexible(
                      child: Text(
                        _extractHours(todayText),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 18, color: AppColors.textDim),
                  ),
                ],
              ),
            ),
            ),
          ),
          // Expandable schedule
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    child: Column(
                      children: [
                        Divider(
                            height: 1,
                            thickness: 0.5,
                            color: AppColors.divider),
                        const SizedBox(height: 10),
                        ...widget.weekdayHours.asMap().entries.map((e) {
                          final isToday = e.key == todayIndex;
                          final parts = e.value.split(': ');
                          final day = parts.isNotEmpty ? parts[0] : e.value;
                          final hours = parts.length > 1 ? parts.sublist(1).join(': ') : '';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                if (isToday)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  )
                                else
                                  const SizedBox(width: 14),
                                SizedBox(
                                  width: 88,
                                  child: Text(day,
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: isToday
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                          color: isToday
                                              ? AppColors.text
                                              : AppColors.textMuted)),
                                ),
                                Expanded(
                                  child: Text(hours,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: isToday
                                              ? AppColors.primaryLight
                                              : AppColors.textMuted)),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  // Extract just the hours part after the colon, e.g. "Monday: 9:00 AM – 5:00 PM" → "9:00 AM – 5:00 PM"
  String _extractHours(String dayText) {
    final idx = dayText.indexOf(': ');
    return idx >= 0 ? dayText.substring(idx + 2) : dayText;
  }
}

// ── Website button ────────────────────────────────────────────────────────────

class _WebsiteButton extends StatefulWidget {
  final String website;
  final VoidCallback onTap;
  final Stop stop;
  const _WebsiteButton(
      {required this.website, required this.onTap, required this.stop});

  @override
  State<_WebsiteButton> createState() => _WebsiteButtonState();
}

class _WebsiteButtonState extends State<_WebsiteButton> {
  bool _pressed = false;

  String get _displayUrl =>
      widget.website.replaceFirst(RegExp(r'^https?://'), '').replaceFirst(RegExp(r'/$'), '');

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      link: true,
      excludeSemantics: true,
      label: 'Open website $_displayUrl',
      onTap: widget.onTap,
      child: GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: _pressed
                ? widget.stop.color.withOpacity(0.12)
                : AppColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _pressed
                  ? widget.stop.color.withOpacity(0.5)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.language_rounded,
                  size: 15, color: widget.stop.color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _displayUrl,
                  style: TextStyle(
                      fontSize: 12,
                      color: widget.stop.color,
                      fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.open_in_new_rounded,
                  size: 12, color: AppColors.textDim),
            ],
          ),
        ),
      ),
      ),
    );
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
          Positioned(
            right: -20,
            top: -20,
            child: Icon(stop.icon, size: 160, color: stop.color.withOpacity(0.08)),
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
    return Semantics(
      button: true,
      label: 'Close',
      onTap: widget.onTap,
      child: GestureDetector(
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
    return Semantics(
      button: true,
      onTap: widget.onTap,
      child: GestureDetector(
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
      ),
    );
  }
}
