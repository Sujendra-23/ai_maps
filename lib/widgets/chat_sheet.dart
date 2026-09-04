import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js' as js;
import '../providers/route_provider.dart';
import '../models/route_plan.dart';
import '../theme.dart';
import 'stop_info_card.dart';

class ChatSheet extends ConsumerStatefulWidget {
  final DraggableScrollableController sheetController;

  const ChatSheet({
    super.key,
    required this.sheetController,
  });

  @override
  ConsumerState<ChatSheet> createState() => _ChatSheetState();
}

class _ChatSheetState extends ConsumerState<ChatSheet> {
  final _textController = TextEditingController();
  ScrollController? _scrollCtrl;
  bool _isListening = false;
  Offset? _handleTapDown;
  double _sheetSize = 0.42;

  static const _min     = 0.13;
  static const _initial = 0.42;
  static const _max     = 0.90;

  @override
  void initState() {
    super.initState();
    widget.sheetController.addListener(_onSheetSize);
  }

  void _onSheetSize() {
    if (!widget.sheetController.isAttached) return;
    final s = widget.sheetController.size;
    if ((s - _sheetSize).abs() > 0.005) setState(() => _sheetSize = s);
  }

  @override
  void dispose() {
    widget.sheetController.removeListener(_onSheetSize);
    _textController.dispose();
    super.dispose();
  }

  void _send([String? preset]) {
    final text = (preset ?? _textController.text).trim();
    if (text.isEmpty) return;
    _textController.clear();
    ref.read(routeProvider.notifier).sendMessage(text);
    _scrollToBottom(delay: 300);
  }

  void _scrollToBottom({int delay = 0}) {
    Future.delayed(Duration(milliseconds: delay), () {
      if (_scrollCtrl?.hasClients == true) {
        _scrollCtrl!.animateTo(
          _scrollCtrl!.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _toggleSheet() {
    if (!widget.sheetController.isAttached) return;
    final target =
        widget.sheetController.size > (_min + 0.04) ? _min : _initial;
    // Defer to the next frame so the pointer-event pipeline has fully settled
    // before we ask DraggableScrollableSheet to animate.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.sheetController.isAttached) return;
      widget.sheetController
          .animateTo(
            target,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
          )
          .catchError(
            (_) => widget.sheetController.jumpTo(target),
          );
    });
  }

  void _toggleListening() {
    if (_isListening) {
      try {
        js.context.callMethod('stopSpeechRecognition', []);
      } catch (_) {}
      setState(() => _isListening = false);
      return;
    }
    setState(() => _isListening = true);
    try {
      js.context.callMethod('startSpeechRecognition', [
        js.JsFunction.withThis((_, dynamic transcript) {
          if (!mounted) return;
          _textController.text = transcript as String;
          setState(() => _isListening = false);
        }),
        js.JsFunction.withThis((_, dynamic reason) {
          if (!mounted) return;
          setState(() => _isListening = false);
        }),
      ]);
    } catch (_) {
      // If the JS call fails for any reason, reset state so the mic button
      // doesn't get stuck in the listening state.
      if (mounted) setState(() => _isListening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(routeProvider);
    ref.listen<RouteState>(routeProvider, (_, __) => _scrollToBottom(delay: 200));

    return DraggableScrollableSheet(
      controller: widget.sheetController,
      initialChildSize: _initial,
      minChildSize: _min,
      maxChildSize: _max,
      snap: true,
      snapSizes: const [_min, _initial, _max],
      builder: (context, scrollController) {
        _scrollCtrl = scrollController;
        return MouseRegion(
          onEnter: (_) {
            try {
              js.context.callMethod('setMapInteractionBlocked', [true]);
            } catch (_) {}
          },
          onExit: (_) {
            try {
              js.context.callMethod('setMapInteractionBlocked', [false]);
            } catch (_) {}
          },
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(
                  color: AppColors.surface.withOpacity(0.97),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(
                    top: BorderSide(color: AppColors.border.withOpacity(0.6), width: 1),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 40,
                      offset: const Offset(0, -8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Handle — Listener bypasses the gesture arena so
                    // DraggableScrollableSheet's drag recognizer can't steal the tap.
                    Semantics(
                      button: true,
                      label: 'Resize chat panel',
                      hint: 'Double tap to expand or collapse',
                      onTap: _toggleSheet,
                      child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) => _handleTapDown = e.position,
                      onPointerUp: (e) {
                        final down = _handleTapDown;
                        _handleTapDown = null;
                        if (down != null &&
                            (e.position - down).distance < 12) {
                          _toggleSheet();
                        }
                      },
                      child: SizedBox(
                        width: double.infinity,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Container(
                              width: 44,
                              height: 4,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppColors.primary, AppColors.primaryLight],
                                ),
                                borderRadius: BorderRadius.circular(2),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.5),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            )
                                .animate(onPlay: (c) => c.repeat(reverse: true))
                                .shimmer(duration: 2400.ms, color: Colors.white.withOpacity(0.5)),
                          ),
                        ),
                      ),
                      ),
                    ),
                    // Body — LayoutBuilder measures real available pixels so we
                    // never overflow regardless of screen size, AND the ListView
                    // stays in the tree at all times so scrollController always
                    // has a client (required for animateTo to work).
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final h = constraints.maxHeight;
                          // Show body only when the sheet has been meaningfully
                          // expanded above minimum (fraction check) AND there are
                          // enough pixels for header + messages + input (pixel check).
                          // Both guards are needed: fraction alone misses tall screens,
                          // pixels alone shows partial content at the collapsed snap.
                          final expanded    = _sheetSize > (_min + 0.10);
                          final showBody    = expanded && h > 155;
                          final showStatBar = expanded && h > 210;
                          return Column(
                            children: [
                              if (showBody)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(20, 6, 16, 12),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(9),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [AppColors.primary, AppColors.primaryLight],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.primary.withOpacity(0.4),
                                              blurRadius: 12,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(Icons.assistant_rounded,
                                            color: Colors.white, size: 16),
                                      )
                                          .animate(onPlay: (c) => c.repeat(reverse: true))
                                          .shimmer(duration: 3000.ms, delay: 800.ms,
                                              color: Colors.white.withOpacity(0.3)),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text('AI Route Planner',
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.text)),
                                            AnimatedSwitcher(
                                              duration: const Duration(milliseconds: 400),
                                              transitionBuilder: (child, anim) => FadeTransition(
                                                opacity: anim,
                                                child: SlideTransition(
                                                  position: Tween<Offset>(
                                                          begin: const Offset(0, 0.3),
                                                          end: Offset.zero)
                                                      .animate(anim),
                                                  child: child,
                                                ),
                                              ),
                                              child: Text(
                                                key: ValueKey(state.currentRoute?.origin),
                                                state.currentRoute != null
                                                    ? '${state.currentRoute!.origin} → ${state.currentRoute!.destination}'
                                                    : 'Ask me where to go',
                                                style: const TextStyle(
                                                    fontSize: 11, color: AppColors.textMuted),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 300),
                                        transitionBuilder: (child, anim) => ScaleTransition(
                                          scale: anim,
                                          child: FadeTransition(opacity: anim, child: child),
                                        ),
                                        child: state.isLoading
                                            ? _PulsingDot(key: const ValueKey('loading'))
                                            : state.currentRoute != null
                                                ? _NewTripButton(
                                                    key: const ValueKey('new'),
                                                    onTap: () => ref.read(routeProvider.notifier).clear())
                                                : const SizedBox.shrink(key: ValueKey('empty')),
                                      ),
                                    ],
                                  ),
                                ),
                              if (showBody && showStatBar)
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 350),
                                  transitionBuilder: (child, anim) => SizeTransition(
                                    sizeFactor: anim,
                                    axisAlignment: -1,
                                    child: FadeTransition(opacity: anim, child: child),
                                  ),
                                  child: state.currentRoute != null
                                      ? _RouteStatBar(
                                          key: ValueKey(state.currentRoute!.origin),
                                          route: state.currentRoute!)
                                      : const SizedBox.shrink(),
                                ),
                              if (showBody)
                                Divider(height: 1, thickness: 0.5, color: AppColors.divider),
                              // ListView is ALWAYS in the tree so scrollController
                              // always has a client — required for animateTo to work.
                              Expanded(
                                child: ListView(
                                  controller: scrollController,
                                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                                  children: showBody ? [
                                    if (state.messages.isEmpty) _WelcomeTips(onTap: _send),
                                    ...state.messages.map((m) => _Bubble(message: m)),
                                    if (state.currentRoute != null) ...[
                                      const SizedBox(height: 8),
                                      ...state.currentRoute!.stops.asMap().entries.map(
                                        (e) => StopInfoCard(
                                          stop: e.value,
                                          index: e.key,
                                          isLast: e.key == state.currentRoute!.stops.length - 1,
                                        )
                                            .animate(delay: (e.key * 100).ms)
                                            .fadeIn(duration: 350.ms)
                                            .slideY(begin: 0.2, end: 0, curve: Curves.easeOutCubic)
                                            .scale(
                                              begin: const Offset(0.94, 0.94),
                                              curve: Curves.easeOutBack,
                                            ),
                                      ),
                                    ],
                                    const SizedBox(height: 16),
                                  ] : const [],
                                ),
                              ),
                              if (showBody)
                                _InputBar(
                                  controller: _textController,
                                  isLoading: state.isLoading,
                                  onSend: _send,
                                  isListening: _isListening,
                                  onMicTap: _toggleListening,
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Pulsing loading dots ────────────────────────────────────────────────────

class _PulsingDot extends StatelessWidget {
  const _PulsingDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Assistant is typing',
      child: Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        3,
        (i) => Container(
          width: 7,
          height: 7,
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          decoration: const BoxDecoration(
              color: AppColors.primary, shape: BoxShape.circle),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true), delay: (i * 200).ms)
            .scaleXY(begin: 0.4, end: 1.1, duration: 560.ms, curve: Curves.easeInOut),
      ),
      ),
    );
  }
}

// ── New trip button ─────────────────────────────────────────────────────────

class _NewTripButton extends StatefulWidget {
  final VoidCallback onTap;
  const _NewTripButton({super.key, required this.onTap});

  @override
  State<_NewTripButton> createState() => _NewTripButtonState();
}

class _NewTripButtonState extends State<_NewTripButton> {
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
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 4),
              const Text('New trip',
                  style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
      ),
    ).animate().fadeIn();
  }
}

// ── Route stat bar ──────────────────────────────────────────────────────────

class _RouteStatBar extends StatelessWidget {
  final RoutePlan route;
  const _RouteStatBar({super.key, required this.route});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryGlow, AppColors.primary],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: AppColors.primary.withOpacity(0.35),
              blurRadius: 16,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          _StatChip(icon: Icons.straighten_rounded, label: route.totalDistance)
              .animate(delay: 80.ms)
              .fadeIn(duration: 300.ms)
              .slideX(begin: -0.2, end: 0, curve: Curves.easeOutCubic),
          Container(
                  width: 1,
                  height: 24,
                  color: Colors.white24,
                  margin: const EdgeInsets.symmetric(horizontal: 12))
              .animate(delay: 140.ms)
              .fadeIn(duration: 200.ms),
          _StatChip(icon: Icons.timer_rounded, label: route.totalTime)
              .animate(delay: 180.ms)
              .fadeIn(duration: 300.ms)
              .slideX(begin: -0.2, end: 0, curve: Curves.easeOutCubic),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(8)),
            child: Text('${route.stops.length} stops',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          )
              .animate(delay: 260.ms)
              .fadeIn(duration: 300.ms)
              .slideX(begin: 0.2, end: 0, curve: Curves.easeOutCubic),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.25, end: 0, curve: Curves.easeOutCubic);
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white70, size: 14),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

// ── Welcome tips ─────────────────────────────────────────────────────────────

class _WelcomeTips extends ConsumerWidget {
  final void Function(String) onTap;
  const _WelcomeTips({required this.onTap});

  static const _defaultTips = [
    ('Drive from LA to SF, stop for coffee and a scenic view', Icons.coffee_rounded),
    ('Road trip NYC to Boston, I want seafood on the way',     Icons.set_meal_rounded),
    ('From Downtown Austin to San Antonio, find good BBQ',     Icons.outdoor_grill_rounded),
    ('Las Vegas to Grand Canyon with a diner and gas stop',    Icons.local_gas_station_rounded),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesServiceProvider);
    final personalised = prefs.getPersonalizedTips();
    final hasPersonalised = personalised.isNotEmpty;
    final tips = hasPersonalised ? personalised : _defaultTips;
    final sectionLabel = hasPersonalised ? 'Suggested for you' : 'Try asking...';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeroCard()
            .animate()
            .fadeIn(duration: 400.ms)
            .slideY(begin: -0.08, end: 0, curve: Curves.easeOutCubic),
        const SizedBox(height: 20),
        Row(
          children: [
            Container(
              width: 3,
              height: 16,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryLight],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(sectionLabel,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3)),
            if (hasPersonalised) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.primaryGlow, AppColors.primary]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome_rounded,
                        size: 9, color: Colors.white),
                    SizedBox(width: 3),
                    Text('AI',
                        style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.3)),
                  ],
                ),
              ),
            ],
          ],
        ).animate(delay: 200.ms).fadeIn(duration: 300.ms).slideX(begin: -0.05),
        const SizedBox(height: 12),
        ...tips.asMap().entries.map((entry) => _TipChip(
              tip: entry.value,
              onTap: onTap,
            )
                .animate(delay: (280 + entry.key * 90).ms)
                .fadeIn(duration: 320.ms)
                .slideY(begin: 0.18, end: 0, curve: Curves.easeOutCubic)
                .scale(begin: const Offset(0.96, 0.96), curve: Curves.easeOutBack)),
        const SizedBox(height: 8),
        Divider(color: AppColors.divider).animate(delay: 650.ms).fadeIn(),
        const SizedBox(height: 4),
      ],
    );
  }
}

// ── Welcome hero card ────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0E1D47), Color(0xFF152B5E), Color(0xFF0D1B3E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.18),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryGlow, AppColors.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.5),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.route_rounded, color: Colors.white, size: 22),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .shimmer(duration: 2500.ms, color: Colors.white.withOpacity(0.3)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShaderMask(
                      shaderCallback: (b) => const LinearGradient(
                        colors: [Colors.white, AppColors.primaryLight],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ).createShader(b),
                      child: const Text(
                        'AI Route Planner',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Your intelligent travel companion',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _FeaturePill(icon: Icons.auto_awesome_rounded, label: 'AI-powered'),
              _FeaturePill(icon: Icons.mic_rounded, label: 'Voice input'),
              _FeaturePill(icon: Icons.map_rounded, label: 'Multi-stop'),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeaturePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.primaryLight),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.primaryLight,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _TipChip extends StatefulWidget {
  final (String, IconData) tip;
  final void Function(String) onTap;
  const _TipChip({required this.tip, required this.onTap});

  @override
  State<_TipChip> createState() => _TipChipState();
}

class _TipChipState extends State<_TipChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      onTap: () => widget.onTap(widget.tip.$1),
      child: GestureDetector(
      onTap: () => widget.onTap(widget.tip.$1),
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _pressed ? AppColors.border : AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _pressed
                  ? AppColors.primary.withOpacity(0.4)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.primaryGlow, AppColors.primary]),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(widget.tip.$2, size: 15, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(widget.tip.$1,
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.primaryLight,
                          fontWeight: FontWeight.w500))),
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 11,
                  color: AppColors.primary.withOpacity(_pressed ? 0.8 : 0.4)),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

// ── Chat bubble ──────────────────────────────────────────────────────────────

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  const _Bubble({required this.message});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: !message.isUser,
      excludeSemantics: true,
      label:
          '${message.isUser ? 'You said' : 'Assistant said'}: ${message.text}',
      child: Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!message.isUser) ...[
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(right: 8, bottom: 2),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.primaryGlow, AppColors.primary]),
                  borderRadius: BorderRadius.circular(8),
                ),
                child:
                    const Icon(Icons.assistant_rounded, size: 14, color: Colors.white),
              ),
            ],
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  gradient: message.isUser
                      ? const LinearGradient(
                          colors: [AppColors.primaryGlow, AppColors.primary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight)
                      : null,
                  color: message.isUser ? null : AppColors.card,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(message.isUser ? 18 : 4),
                    bottomRight: Radius.circular(message.isUser ? 4 : 18),
                  ),
                  border: message.isUser
                      ? null
                      : Border.all(color: AppColors.border, width: 0.5),
                  boxShadow: [
                    BoxShadow(
                        color: (message.isUser
                                ? AppColors.primary
                                : Colors.black)
                            .withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: Text(
                  message.text,
                  style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: message.isUser ? Colors.white : AppColors.text,
                      fontWeight:
                          message.isUser ? FontWeight.w500 : FontWeight.w400),
                ),
              ),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 280.ms)
        .slideY(begin: 0.18, end: 0, curve: Curves.easeOutCubic)
        .scale(
          begin: const Offset(0.90, 0.90),
          end: const Offset(1, 1),
          curve: Curves.easeOutBack,
        ),
    );
  }
}

// ── Input bar ────────────────────────────────────────────────────────────────

class _InputBar extends StatefulWidget {
  final TextEditingController controller;
  final bool isLoading;
  final bool isListening;
  final void Function([String?]) onSend;
  final VoidCallback onMicTap;

  const _InputBar({
    required this.controller,
    required this.isLoading,
    required this.onSend,
    required this.isListening,
    required this.onMicTap,
  });

  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar> {
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() => setState(() => _focused = _focusNode.hasFocus));
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = widget.isListening
        ? Colors.red.shade700
        : _focused
            ? AppColors.primary
            : AppColors.border;
    final glowColor = widget.isListening
        ? Colors.red.withOpacity(0.12)
        : _focused
            ? AppColors.primary.withOpacity(0.14)
            : Colors.black.withOpacity(0.2);

    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 10, 16, MediaQuery.of(context).padding.bottom + 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider, width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(color: glowColor, blurRadius: 8, offset: const Offset(0, 2)),
                  if (_focused && !widget.isListening)
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.08),
                      blurRadius: 18,
                      spreadRadius: 2,
                    ),
                ],
              ),
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                style: const TextStyle(fontSize: 14, color: AppColors.text),
                decoration: InputDecoration(
                  hintText: widget.isListening
                      ? 'Listening...'
                      : 'Ask me anything about your trip...',
                  hintStyle: TextStyle(
                    color: widget.isListening ? Colors.red.shade400 : AppColors.textDim,
                    fontSize: 14,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  border: InputBorder.none,
                  prefixIcon: widget.isListening
                      ? Icon(Icons.mic_rounded, color: Colors.red.shade400, size: 20)
                          .animate(onPlay: (c) => c.repeat())
                          .fadeIn(duration: 600.ms)
                          .then()
                          .fadeOut(duration: 600.ms)
                      : Icon(Icons.search_rounded,
                          color: _focused ? AppColors.primaryLight : AppColors.textDim,
                          size: 20),
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => widget.onSend(),
                maxLines: null,
                enabled: !widget.isLoading && !widget.isListening,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _IconButton(
            onTap: widget.isLoading ? null : widget.onMicTap,
            semanticLabel: widget.isListening ? 'Stop voice input' : 'Start voice input',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: widget.isListening
                    ? Colors.red.shade900.withOpacity(0.5)
                    : AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: widget.isListening ? Colors.red.shade700 : AppColors.border),
              ),
              child: Center(
                child: Icon(
                  widget.isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                  color:
                      widget.isListening ? Colors.red.shade400 : AppColors.textMuted,
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _IconButton(
            onTap: widget.isLoading ? null : () => widget.onSend(),
            semanticLabel: 'Send message',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: widget.isLoading
                    ? null
                    : const LinearGradient(
                        colors: [AppColors.primaryGlow, AppColors.primary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                color: widget.isLoading ? AppColors.card : null,
                borderRadius: BorderRadius.circular(14),
                boxShadow: widget.isLoading
                    ? []
                    : [
                        BoxShadow(
                            color: AppColors.primary.withOpacity(0.45),
                            blurRadius: 14,
                            offset: const Offset(0, 4))
                      ],
              ),
              child: Center(
                child: widget.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.primary))
                    : const Icon(Icons.send_rounded, color: Colors.white, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String semanticLabel;
  const _IconButton({
    required this.child,
    required this.semanticLabel,
    this.onTap,
  });

  @override
  State<_IconButton> createState() => _IconButtonState();
}

class _IconButtonState extends State<_IconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      label: widget.semanticLabel,
      onTap: widget.onTap,
      child: GestureDetector(
      onTap: widget.onTap,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: widget.child,
      ),
      ),
    );
  }
}
