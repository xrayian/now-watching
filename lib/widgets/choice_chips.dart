import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';
import 'motion.dart';

class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    required this.options,
    required this.selected,
    required this.onSelected,
    this.outlined = false,
    super.key,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (final (value, label) in options)
            _Pill(
              label: label,
              selected: value == selected,
              outlined: outlined,
              onTap: () {
                if (value == selected) return;
                HapticFeedback.selectionClick();
                onSelected(value);
              },
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.outlined,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool outlined;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.short);
    final bg = selected
        ? Palette.accent
        : (outlined ? const Color(0x59000000) : Palette.surface);
    final fg = selected ? Palette.accentInk : Palette.text;
    final border = selected
        ? Palette.accent
        : (outlined ? const Color(0x8CFFFFFF) : Palette.surface);
    return Semantics(
      selected: selected,
      button: true,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: duration,
            curve: Motion.standard,
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: ShapeDecoration(
              color: bg,
              shape: StadiumBorder(side: BorderSide(color: border)),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AnimatedDefaultTextStyle(
                duration: duration,
                style: TextStyle(
                  color: fg,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  fontSize: 14,
                ),
                child: Text(label),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class UnderlineTabs<T> extends StatelessWidget {
  const UnderlineTabs({
    required this.options,
    required this.selected,
    required this.onSelected,
    this.divider = true,
    super.key,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.short);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: divider
            ? const Border(bottom: BorderSide(color: Palette.surfaceRaised))
            : null,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            for (final (value, label) in options)
              Semantics(
                selected: value == selected,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (value == selected) return;
                    HapticFeedback.selectionClick();
                    onSelected(value);
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: AnimatedDefaultTextStyle(
                            duration: duration,
                            style: TextStyle(
                              color: value == selected ? Palette.text : Palette.textMuted,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                            child: Text(label),
                          ),
                        ),
                        _Bar(on: value == selected, duration: duration),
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
}

class _Bar extends StatelessWidget {
  const _Bar({required this.on, required this.duration});

  final bool on;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: duration,
      curve: Motion.decelerate,
      height: 3,
      width: on ? 28 : 0,
      decoration: BoxDecoration(
        color: Palette.accent,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

class SegmentTabs<T> extends StatelessWidget {
  const SegmentTabs({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.medium);
    final index = options.indexWhere((o) => o.$1 == selected).clamp(0, options.length - 1);
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Palette.glassBorder),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth / options.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: duration,
                curve: Motion.standard,
                left: width * index,
                top: 0,
                bottom: 0,
                width: width,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Palette.accent,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(color: Palette.accentGlow, blurRadius: 12, offset: Offset(0, 2)),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (value, label) in options)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: value == selected,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (value == selected) return;
                            HapticFeedback.selectionClick();
                            onSelected(value);
                          },
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: duration,
                              curve: Motion.standard,
                              style: TextStyle(
                                color: value == selected ? Palette.accentInk : Palette.textMuted,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(label, maxLines: 1),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
