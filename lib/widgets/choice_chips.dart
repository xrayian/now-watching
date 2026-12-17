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
    this.top = false,
    this.thickness = 3,
    this.fontSize = 14,
    this.divider = true,
    super.key,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool top;
  final double thickness;
  final double fontSize;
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
                        if (top) _Bar(on: value == selected, thickness: thickness, duration: duration),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: AnimatedDefaultTextStyle(
                            duration: duration,
                            style: TextStyle(
                              color: value == selected ? Palette.text : Palette.textMuted,
                              fontWeight: FontWeight.w700,
                              fontSize: fontSize,
                            ),
                            child: Text(label),
                          ),
                        ),
                        if (!top) _Bar(on: value == selected, thickness: thickness, duration: duration),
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
  const _Bar({required this.on, required this.thickness, required this.duration});

  final bool on;
  final double thickness;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: duration,
      curve: Motion.decelerate,
      height: thickness,
      width: on ? 28 : 0,
      decoration: BoxDecoration(
        color: Palette.accent,
        borderRadius: BorderRadius.circular(thickness),
      ),
    );
  }
}
