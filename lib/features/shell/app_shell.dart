import 'dart:ui' show ImageFilter;

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../widgets/motion.dart';
import 'tab_reselect.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _navVisible = true;

  static const _items = [
    (LucideIcons.house, 'Home'),
    (LucideIcons.search, 'Search'),
    (LucideIcons.sparkles, 'For you'),
    (LucideIcons.libraryBig, 'Library'),
  ];

  void _showNav(bool visible) {
    if (visible != _navVisible) setState(() => _navVisible = visible);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n.metrics.pixels <= n.metrics.minScrollExtent + 8) {
      _showNav(true);
    } else if (n is UserScrollNotification) {
      if (n.direction == ScrollDirection.reverse) _showNav(false);
      if (n.direction == ScrollDirection.forward) _showNav(true);
    } else if (n is ScrollEndNotification && n.metrics.extentAfter < 24) {
      _showNav(true);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    void select(int index) {
      _showNav(true);
      HapticFeedback.selectionClick();
      if (index == shell.currentIndex) {
        ref.read(tabReselectProvider.notifier).tap(index);
        shell.goBranch(index, initialLocation: true);
      } else {
        shell.goBranch(index);
      }
    }

    return PopScope(
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _showNav(true);
        shell.goBranch(0);
      },
      child: Scaffold(
        backgroundColor: Palette.black,
        extendBody: true,
        body: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: shell,
        ),
        bottomNavigationBar: AnimatedSlide(
          offset: _navVisible ? Offset.zero : const Offset(0, 1.2),
          duration: Motion.of(context, Motion.medium),
          curve: Motion.decelerate,
          child: AnimatedOpacity(
            opacity: _navVisible ? 1 : 0,
            duration: Motion.of(context, Motion.medium),
            child: IgnorePointer(
              ignoring: !_navVisible,
              child: _GlassNav(
                items: _items,
                index: shell.currentIndex,
                onSelect: select,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassNav extends StatelessWidget {
  const _GlassNav({
    required this.items,
    required this.index,
    required this.onSelect,
  });

  final List<(IconData, String)> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    final height = 64.0 + (scale - 1) * 24;
    final duration = Motion.of(context, Motion.medium);
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottom + 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: Palette.glass,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Palette.glassBorder),
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  final width = box.maxWidth / items.length;
                  return Stack(
                    children: [
                      AnimatedPositioned(
                        duration: duration,
                        curve: Motion.decelerate,
                        left: index * width + 8,
                        width: width - 16,
                        top: 7,
                        bottom: 7,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Palette.accentGlow,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Palette.accent.withAlpha(0x33)),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < items.length; i++)
                            Expanded(
                              child: _NavItem(
                                icon: items[i].$1,
                                label: items[i].$2,
                                selected: i == index,
                                onTap: () => onSelect(i),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.short);
    final color = selected ? Palette.accent : Palette.textMuted;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        scale: 0.9,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.08 : 1,
              duration: duration,
              curve: Motion.decelerate,
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: color),
                duration: duration,
                builder: (_, c, _) => Icon(icon, size: 22, color: c),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: duration,
              style: TextStyle(
                color: selected ? Palette.text : Palette.textMuted,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              child: Text(label, maxLines: 1),
            ),
          ],
        ),
      ),
    );
  }
}
