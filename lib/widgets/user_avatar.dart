import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';
import '../app/theme.dart';
import '../domain/avatars.dart';
import '../state/core_providers.dart';
import '../state/settings_notifier.dart';
import 'cached_image.dart';
import 'motion.dart';

class UserAvatar extends ConsumerWidget {
  const UserAvatar({this.size = 56, this.ring = true, super.key});

  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final choice = ref.watch(settingsProvider.select((s) => s.avatar));
    final name = user?.name.trim() ?? '';
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final art = AvatarArt.byId(choice);
    final photo = choice == AvatarArt.initial ? null : user?.photoUrl;
    final Widget face;
    if (art != null) {
      face = _Art(asset: art.asset, size: size);
    } else if (photo != null) {
      face = Image(
        image: DiskCachedImage(photo),
        fit: BoxFit.cover,
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _Initial(initial: initial, size: size),
      );
    } else {
      face = _Initial(initial: initial, size: size);
    }
    return Container(
      width: size,
      height: size,
      padding: ring ? EdgeInsets.all(size > 40 ? 2.5 : 1.5) : null,
      decoration: ring
          ? const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Palette.accentSoft, Palette.accentDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            )
          : null,
      child: ClipOval(
        child: PopSwitcher(child: KeyedSubtree(key: ValueKey((choice, photo)), child: face)),
      ),
    );
  }
}

class _Art extends StatelessWidget {
  const _Art({required this.asset, required this.size});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          colors: [Color(0xFF3A3A3A), Palette.surfaceHigh],
          center: Alignment(-0.3, -0.4),
          radius: 0.9,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(size * 0.14),
        child: Image.asset(asset, filterQuality: FilterQuality.medium),
      ),
    );
  }
}

class _Initial extends StatelessWidget {
  const _Initial({required this.initial, required this.size});

  final String initial;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Palette.accent, Palette.accentDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(
        initial,
        style: AppTheme.display(size * 0.42).copyWith(color: Palette.accentInk),
      ),
    );
  }
}

void showAvatarPicker(BuildContext context, WidgetRef ref) {
  final user = ref.read(authStateProvider).value;
  final settings = ref.read(settingsProvider.notifier);
  final hasPhoto = user?.photoUrl != null;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Palette.surface,
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
    builder: (sheet) => Consumer(
      builder: (context, ref, _) {
        final current = ref.watch(settingsProvider.select((s) => s.avatar));
        final photo = user?.photoUrl;
        void pick(String id) {
          HapticFeedback.selectionClick();
          settings.setAvatar(id);
        }

        bool on(String id) => switch (id) {
          AvatarArt.google => (current.isEmpty || current == AvatarArt.google) && hasPhoto,
          AvatarArt.initial => current == AvatarArt.initial || (current.isEmpty && !hasPhoto),
          _ => current == id,
        };

        return CustomScrollView(
          shrinkWrap: true,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              sliver: SliverToBoxAdapter(
                child: Text('Profile picture', style: AppTheme.display(22)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Saved to your account. The art ships with the app, so nothing is uploaded.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.paddingOf(sheet).bottom),
              sliver: SliverGrid.count(
                crossAxisCount: 4,
                mainAxisSpacing: 14,
                crossAxisSpacing: 12,
                childAspectRatio: 0.78,
                children: [
                  if (photo != null)
                    _Choice(
                      label: 'Google',
                      selected: on(AvatarArt.google),
                      onTap: () => pick(AvatarArt.google),
                      child: Image(image: DiskCachedImage(photo), fit: BoxFit.cover),
                    ),
                  _Choice(
                    label: 'Initial',
                    selected: on(AvatarArt.initial),
                    onTap: () => pick(AvatarArt.initial),
                    child: LayoutBuilder(
                      builder: (_, box) => _Initial(
                        initial: (user?.name.trim().isNotEmpty ?? false)
                            ? user!.name.trim().characters.first.toUpperCase()
                            : '?',
                        size: box.maxWidth,
                      ),
                    ),
                  ),
                  for (final a in AvatarArt.all)
                    _Choice(
                      label: a.label,
                      selected: on(a.id),
                      onTap: () => pick(a.id),
                      child: LayoutBuilder(builder: (_, box) => _Art(asset: a.asset, size: box.maxWidth)),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                children: [
                  AnimatedContainer(
                    duration: Motion.of(context, Motion.short),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? Palette.accent : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: ClipOval(child: SizedBox.expand(child: child)),
                  ),
                  if (selected)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: Palette.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Palette.surface, width: 2),
                        ),
                        child: const Icon(LucideIcons.check, size: 13, color: Palette.accentInk),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Palette.accentSoft : Palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
