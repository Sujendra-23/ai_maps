import 'package:flutter/material.dart';
import '../models/stop.dart';
import '../theme.dart';
import 'stop_detail_sheet.dart';

class StopInfoCard extends StatefulWidget {
  final Stop stop;
  final int index;
  final bool isLast;

  const StopInfoCard(
      {super.key, required this.stop, required this.index, this.isLast = false});

  @override
  State<StopInfoCard> createState() => _StopInfoCardState();
}

class _StopInfoCardState extends State<StopInfoCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label:
          'Stop ${widget.index + 1}: ${widget.stop.name}, ${widget.stop.label}. ${widget.stop.description}',
      hint: 'Double tap for details',
      onTap: () => StopDetailSheet.show(context, widget.stop),
      child: GestureDetector(
      onTap: () => StopDetailSheet.show(context, widget.stop),
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Timeline column
              SizedBox(
                width: 40,
                child: Column(
                  children: [
                    Container(
                      width: 2,
                      height: 10,
                      color: widget.index == 0
                          ? Colors.transparent
                          : AppColors.border,
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            widget.stop.color,
                            widget.stop.color.withOpacity(0.7)
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: widget.stop.color
                                .withOpacity(_pressed ? 0.7 : 0.4),
                            blurRadius: _pressed ? 16 : 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(widget.stop.icon, size: 16, color: Colors.white),
                    ),
                    if (!widget.isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: AppColors.border,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Card
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      widget.stop.color.withOpacity(_pressed ? 0.10 : 0.06),
                      AppColors.card,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _pressed
                          ? widget.stop.color.withOpacity(0.45)
                          : widget.stop.color.withOpacity(0.2),
                      width: _pressed ? 1.5 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(_pressed ? 0.1 : 0.25),
                        blurRadius: _pressed ? 4 : 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15.5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Left accent bar
                        Container(
                          width: 4,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                widget.stop.color,
                                widget.stop.color.withOpacity(0.5),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.stop.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                            color: AppColors.text),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        widget.stop.description,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted,
                                            height: 1.4),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 9, vertical: 4),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            widget.stop.color,
                                            widget.stop.color.withOpacity(0.75)
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: [
                                          BoxShadow(
                                            color: widget.stop.color.withOpacity(0.3),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        widget.stop.label.toUpperCase(),
                                        style: const TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            letterSpacing: 0.5),
                                      ),
                                    ),
                                    if (widget.stop.detour != null &&
                                        widget.stop.detour != 'None') ...[
                                      const SizedBox(height: 5),
                                      Row(
                                        children: [
                                          Icon(Icons.alt_route_rounded,
                                              size: 10, color: Colors.orange.shade400),
                                          const SizedBox(width: 3),
                                          Text(widget.stop.detour!,
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.orange.shade400,
                                                  fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    const Icon(Icons.chevron_right_rounded,
                                        size: 16, color: AppColors.textDim),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
