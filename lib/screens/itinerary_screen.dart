import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/itinerary.dart';
import '../providers/itinerary_provider.dart';
import '../theme.dart';

class ItineraryScreen extends ConsumerStatefulWidget {
  const ItineraryScreen({super.key});

  @override
  ConsumerState<ItineraryScreen> createState() => _ItineraryScreenState();
}

class _ItineraryScreenState extends ConsumerState<ItineraryScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final _dayScrollController = ScrollController();

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _dayScrollController.dispose();
    super.dispose();
  }

  void _send([String? preset]) {
    final text = (preset ?? _textController.text).trim();
    if (text.isEmpty) return;
    _textController.clear();
    ref.read(itineraryProvider.notifier).sendMessage(text);
    _scrollToBottom(delay: 600);
  }

  void _scrollToBottom({int delay = 0}) {
    Future.delayed(Duration(milliseconds: delay), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
    ));

    ref.listen<ItineraryState>(itineraryProvider, (_, __) {
      _scrollToBottom(delay: 300);
    });

    final state = ref.watch(itineraryProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          // Subtle gradient background
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.6),
                  radius: 1.2,
                  colors: [Color(0xFF0D1B3E), AppColors.bg],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _TopBar(
                  hasItinerary: state.currentItinerary != null,
                  onNew: () => ref.read(itineraryProvider.notifier).clear(),
                ),
                Expanded(
                  child: state.currentItinerary == null
                      ? _WelcomeView(
                          messages: state.messages,
                          isLoading: state.isLoading,
                          scrollController: _scrollController,
                          onSend: _send,
                        )
                      : _ItineraryView(
                          itinerary: state.currentItinerary!,
                          selectedDay: state.selectedDay,
                          messages: state.messages,
                          isLoading: state.isLoading,
                          scrollController: _scrollController,
                          dayScrollController: _dayScrollController,
                          onDaySelected: (i) =>
                              ref.read(itineraryProvider.notifier).selectDay(i),
                        ),
                ),
                _InputBar(
                  controller: _textController,
                  isLoading: state.isLoading,
                  hasItinerary: state.currentItinerary != null,
                  onSend: _send,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top bar ───────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final bool hasItinerary;
  final VoidCallback onNew;
  const _TopBar({required this.hasItinerary, required this.onNew});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 10),
          decoration: BoxDecoration(
            color: AppColors.surface.withOpacity(0.6),
            border: Border(
              bottom: BorderSide(color: AppColors.border.withOpacity(0.5)),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: AppColors.primaryLight, size: 18),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7B4FE9).withOpacity(0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(Icons.calendar_month_rounded,
                    color: Colors.white, size: 16),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .shimmer(
                      duration: 3000.ms,
                      delay: 1000.ms,
                      color: Colors.white.withOpacity(0.25)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShaderMask(
                      shaderCallback: (b) => const LinearGradient(
                        colors: [Colors.white, Color(0xFFBBB3FF)],
                      ).createShader(b),
                      child: const Text(
                        'AI Itinerary Planner',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Text(
                      'Day-by-day travel plans',
                      style: TextStyle(
                          fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              if (hasItinerary)
                Semantics(
                  button: true,
                  label: 'Start new itinerary',
                  onTap: onNew,
                  child: GestureDetector(
                  onTap: onNew,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.add_rounded,
                            size: 14, color: AppColors.textMuted),
                        SizedBox(width: 4),
                        Text('New',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  ),
                ).animate().fadeIn(),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.2, end: 0);
  }
}

// ── Welcome view ──────────────────────────────────────────────────────────────

class _WelcomeView extends StatelessWidget {
  final List<ItineraryMessage> messages;
  final bool isLoading;
  final ScrollController scrollController;
  final void Function(String) onSend;

  const _WelcomeView({
    required this.messages,
    required this.isLoading,
    required this.scrollController,
    required this.onSend,
  });

  static final _suggestions = [
    ('5-day trip to Tokyo in spring', Icons.travel_explore_rounded),
    ('Weekend in Paris on a budget', Icons.local_cafe_rounded),
    ('10-day Southeast Asia adventure', Icons.flight_takeoff_rounded),
    ('Family road trip to Yellowstone, 4 days', Icons.park_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      children: [
        if (messages.isEmpty) ...[
          _HeroCard()
              .animate()
              .fadeIn(duration: 400.ms)
              .slideY(begin: -0.06, end: 0, curve: Curves.easeOutCubic),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Try asking...',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ).animate(delay: 200.ms).fadeIn(duration: 300.ms),
          const SizedBox(height: 12),
          ..._suggestions.asMap().entries.map(
                (e) => _SuggestionChip(
                  label: e.value.$1,
                  icon: e.value.$2,
                  onTap: onSend,
                )
                    .animate(delay: (280 + e.key * 80).ms)
                    .fadeIn(duration: 300.ms)
                    .slideY(begin: 0.15, end: 0, curve: Curves.easeOutCubic),
              ),
        ] else ...[
          ...messages.map((m) => _Bubble(message: m)),
          if (isLoading) _LoadingBubble(),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF12103A), Color(0xFF1A1060), Color(0xFF0D1038)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFF7B4FE9).withOpacity(0.35), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7B4FE9).withOpacity(0.2),
            blurRadius: 30,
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
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7B4FE9).withOpacity(0.5),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.map_rounded, color: Colors.white, size: 22),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .shimmer(
                      duration: 2800.ms,
                      color: Colors.white.withOpacity(0.3)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShaderMask(
                      shaderCallback: (b) => const LinearGradient(
                        colors: [Colors.white, Color(0xFFBBB3FF)],
                      ).createShader(b),
                      child: const Text(
                        'AI Itinerary Planner',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Plan your perfect trip, day by day',
                      style:
                          TextStyle(fontSize: 12, color: AppColors.textMuted),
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
              _FeaturePill(icon: Icons.calendar_today_rounded, label: 'Multi-day'),
              _FeaturePill(icon: Icons.tune_rounded, label: 'Personalised'),
              _FeaturePill(icon: Icons.edit_rounded, label: 'Modifiable'),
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
        color: const Color(0xFF7B4FE9).withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFF7B4FE9).withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFFBBB3FF)),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFFBBB3FF),
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _SuggestionChip extends StatefulWidget {
  final String label;
  final IconData icon;
  final void Function(String) onTap;
  const _SuggestionChip(
      {required this.label, required this.icon, required this.onTap});

  @override
  State<_SuggestionChip> createState() => _SuggestionChipState();
}

class _SuggestionChipState extends State<_SuggestionChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      onTap: () => widget.onTap(widget.label),
      child: GestureDetector(
      onTap: () => widget.onTap(widget.label),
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
                  ? const Color(0xFF7B4FE9).withOpacity(0.5)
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
                      colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)]),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7B4FE9).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(widget.icon, size: 15, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(widget.label,
                    style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFFBBB3FF),
                        fontWeight: FontWeight.w500)),
              ),
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 11,
                  color: const Color(0xFF7B4FE9)
                      .withOpacity(_pressed ? 0.8 : 0.4)),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

// ── Itinerary view ────────────────────────────────────────────────────────────

class _ItineraryView extends StatelessWidget {
  final Itinerary itinerary;
  final int selectedDay;
  final List<ItineraryMessage> messages;
  final bool isLoading;
  final ScrollController scrollController;
  final ScrollController dayScrollController;
  final void Function(int) onDaySelected;

  const _ItineraryView({
    required this.itinerary,
    required this.selectedDay,
    required this.messages,
    required this.isLoading,
    required this.scrollController,
    required this.dayScrollController,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    final day = itinerary.days.isNotEmpty
        ? itinerary.days[selectedDay.clamp(0, itinerary.days.length - 1)]
        : null;

    return Column(
      children: [
        // Hero + day selector (fixed top)
        _ItineraryHeroCard(itinerary: itinerary)
            .animate()
            .fadeIn(duration: 350.ms)
            .slideY(begin: -0.1, end: 0, curve: Curves.easeOutCubic),
        const SizedBox(height: 8),
        _DaySelector(
          days: itinerary.days,
          selectedIndex: selectedDay,
          scrollController: dayScrollController,
          onSelect: onDaySelected,
        ).animate(delay: 100.ms).fadeIn(duration: 300.ms),
        Divider(height: 1, color: AppColors.divider),
        // Day activities (scrollable)
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                        begin: const Offset(0.05, 0), end: Offset.zero)
                    .animate(anim),
                child: child,
              ),
            ),
            child: day != null
                ? _DayActivitiesView(
                    key: ValueKey(selectedDay),
                    day: day,
                    scrollController: scrollController,
                    messages: messages,
                    isLoading: isLoading,
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

class _ItineraryHeroCard extends StatelessWidget {
  final Itinerary itinerary;
  const _ItineraryHeroCard({required this.itinerary});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF12103A), Color(0xFF1A1060)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: const Color(0xFF7B4FE9).withOpacity(0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7B4FE9).withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)]),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.public_rounded,
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  itinerary.title,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  itinerary.destination,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${itinerary.totalDays} days',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
              ),
              if (itinerary.budget != null) ...[
                const SizedBox(height: 4),
                Text(
                  itinerary.budget!,
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DaySelector extends StatelessWidget {
  final List<ItineraryDay> days;
  final int selectedIndex;
  final ScrollController scrollController;
  final void Function(int) onSelect;

  const _DaySelector({
    required this.days,
    required this.selectedIndex,
    required this.scrollController,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.builder(
        controller: scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: days.length,
        itemBuilder: (context, i) {
          final isSelected = i == selectedIndex;
          return Semantics(
            button: true,
            selected: isSelected,
            excludeSemantics: true,
            label: 'Day ${days[i].day}',
            onTap: () => onSelect(i),
            child: GestureDetector(
            onTap: () => onSelect(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(
                        colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)])
                    : null,
                color: isSelected ? null : AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? Colors.transparent
                      : AppColors.border,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF7B4FE9).withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : null,
              ),
              child: Text(
                'Day ${days[i].day}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.textMuted,
                ),
              ),
            ),
            ),
          );
        },
      ),
    );
  }
}

class _DayActivitiesView extends StatelessWidget {
  final ItineraryDay day;
  final ScrollController scrollController;
  final List<ItineraryMessage> messages;
  final bool isLoading;

  const _DayActivitiesView({
    super.key,
    required this.day,
    required this.scrollController,
    required this.messages,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        // Day header
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Day ${day.day} — ${day.title}',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text),
                    ),
                    if (day.description != null)
                      Text(day.description!,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 300.ms),
        // Activity timeline
        ...day.activities.asMap().entries.map(
              (e) => _ActivityTile(
                activity: e.value,
                isLast: e.key == day.activities.length - 1,
              )
                  .animate(delay: (e.key * 70).ms)
                  .fadeIn(duration: 320.ms)
                  .slideY(begin: 0.12, end: 0, curve: Curves.easeOutCubic),
            ),
        // Conversation messages below activities
        if (messages.length > 2) ...[
          const SizedBox(height: 12),
          Divider(color: AppColors.divider),
          const SizedBox(height: 8),
          const Text('Conversation',
              style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4)),
          const SizedBox(height: 8),
          ...messages.skip(2).map((m) => _Bubble(message: m)),
        ],
        if (isLoading) _LoadingBubble(),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _ActivityTile extends StatefulWidget {
  final ItineraryActivity activity;
  final bool isLast;
  const _ActivityTile({required this.activity, required this.isLast});

  @override
  State<_ActivityTile> createState() => _ActivityTileState();
}

class _ActivityTileState extends State<_ActivityTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline column
          SizedBox(
            width: 52,
            child: Column(
              children: [
                // Time label
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    a.time,
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()]),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 6),
                // Dot
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: a.color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: a.color.withOpacity(0.5),
                          blurRadius: 6,
                          spreadRadius: 1)
                    ],
                  ),
                ),
                // Line
                if (!widget.isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            a.color.withOpacity(0.4),
                            Colors.transparent,
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 16),
              ],
            ),
          ),
          // Activity card
          Expanded(
            child: Semantics(
              button: true,
              expanded: _expanded,
              hint: 'Double tap for details',
              onTap: () => setState(() => _expanded = !_expanded),
              child: GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.only(left: 8, bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _expanded
                        ? a.color.withOpacity(0.4)
                        : AppColors.border,
                  ),
                  boxShadow: _expanded
                      ? [
                          BoxShadow(
                            color: a.color.withOpacity(0.15),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          )
                        ]
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: a.color.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(a.icon, size: 14, color: a.color),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            a.name,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: a.color.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            a.typeLabel,
                            style: TextStyle(
                                fontSize: 10,
                                color: a.color,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      a.description,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted, height: 1.4),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: _expanded
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 8),
                                Divider(color: AppColors.divider, height: 1),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    if (a.duration.isNotEmpty) ...[
                                      _InfoChip(
                                        icon: Icons.access_time_rounded,
                                        label: a.duration,
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    if (a.cost != null)
                                      _InfoChip(
                                        icon: Icons.attach_money_rounded,
                                        label: a.cost!,
                                      ),
                                  ],
                                ),
                                if (a.address != null) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(Icons.location_on_rounded,
                                          size: 12,
                                          color: AppColors.textMuted),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          a.address!,
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMuted),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (a.tips != null) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF7B4FE9)
                                          .withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: const Color(0xFF7B4FE9)
                                              .withOpacity(0.2)),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.lightbulb_rounded,
                                            size: 12,
                                            color: Color(0xFFBBB3FF)),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            a.tips!,
                                            style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFFBBB3FF),
                                                height: 1.4),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : const SizedBox.shrink(),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: AppColors.textDim,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.textMuted),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// ── Chat bubbles ──────────────────────────────────────────────────────────────

class _Bubble extends StatelessWidget {
  final ItineraryMessage message;
  const _Bubble({required this.message});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: !message.isUser,
      excludeSemantics: true,
      label:
          '${message.isUser ? 'You said' : 'Assistant said'}: ${message.text}',
      child: Align(
      alignment:
          message.isUser ? Alignment.centerRight : Alignment.centerLeft,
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
                      colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)]),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.assistant_rounded,
                    size: 14, color: Colors.white),
              ),
            ],
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  gradient: message.isUser
                      ? const LinearGradient(
                          colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight)
                      : null,
                  color: message.isUser ? null : AppColors.card,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft:
                        Radius.circular(message.isUser ? 18 : 4),
                    bottomRight:
                        Radius.circular(message.isUser ? 4 : 18),
                  ),
                  border: message.isUser
                      ? null
                      : Border.all(color: AppColors.border, width: 0.5),
                  boxShadow: [
                    BoxShadow(
                        color: (message.isUser
                                ? const Color(0xFF7B4FE9)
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
                      color: message.isUser
                          ? Colors.white
                          : AppColors.text,
                      fontWeight: message.isUser
                          ? FontWeight.w500
                          : FontWeight.w400),
                ),
              ),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 280.ms)
        .slideY(begin: 0.15, end: 0, curve: Curves.easeOutCubic),
    );
  }
}

class _LoadingBubble extends StatelessWidget {
  const _LoadingBubble();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Assistant is typing',
      child: Align(
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)]),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.assistant_rounded,
                size: 14, color: Colors.white),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                3,
                (i) => Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: const BoxDecoration(
                      color: Color(0xFF7B4FE9), shape: BoxShape.circle),
                )
                    .animate(
                        onPlay: (c) => c.repeat(reverse: true),
                        delay: (i * 200).ms)
                    .scaleXY(
                        begin: 0.4,
                        end: 1.1,
                        duration: 560.ms,
                        curve: Curves.easeInOut),
              ),
            ),
          ),
        ],
      ),
      ),
    ).animate().fadeIn(duration: 250.ms);
  }
}

// ── Input bar ─────────────────────────────────────────────────────────────────

class _InputBar extends StatefulWidget {
  final TextEditingController controller;
  final bool isLoading;
  final bool hasItinerary;
  final void Function([String?]) onSend;

  const _InputBar({
    required this.controller,
    required this.isLoading,
    required this.hasItinerary,
    required this.onSend,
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
    _focusNode
        .addListener(() => setState(() => _focused = _focusNode.hasFocus));
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = const Color(0xFF7B4FE9);
    final borderColor = _focused ? accent : AppColors.border;
    final hintText = widget.hasItinerary
        ? 'Ask to modify your itinerary...'
        : 'Describe your dream trip...';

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
                boxShadow: _focused
                    ? [
                        BoxShadow(
                            color: accent.withOpacity(0.12),
                            blurRadius: 12,
                            spreadRadius: 2),
                      ]
                    : [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 8),
                      ],
              ),
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                style: const TextStyle(fontSize: 14, color: AppColors.text),
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: const TextStyle(
                      color: AppColors.textDim, fontSize: 14),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 13),
                  border: InputBorder.none,
                  prefixIcon: Icon(
                    widget.hasItinerary
                        ? Icons.edit_rounded
                        : Icons.explore_rounded,
                    color:
                        _focused ? const Color(0xFFBBB3FF) : AppColors.textDim,
                    size: 20,
                  ),
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => widget.onSend(),
                maxLines: null,
                enabled: !widget.isLoading,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            enabled: !widget.isLoading,
            label: 'Send message',
            onTap: widget.isLoading ? null : () => widget.onSend(),
            child: GestureDetector(
            onTap: widget.isLoading ? null : () => widget.onSend(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: widget.isLoading
                    ? null
                    : const LinearGradient(
                        colors: [Color(0xFF7B4FE9), Color(0xFF5B6CF7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                color: widget.isLoading ? AppColors.card : null,
                borderRadius: BorderRadius.circular(14),
                boxShadow: widget.isLoading
                    ? []
                    : [
                        BoxShadow(
                            color: const Color(0xFF7B4FE9).withOpacity(0.45),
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
                            strokeWidth: 2,
                            color: Color(0xFF7B4FE9)),
                      )
                    : const Icon(Icons.send_rounded,
                        color: Colors.white, size: 18),
              ),
            ),
            ),
          ),
        ],
      ),
    );
  }
}
