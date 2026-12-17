import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/motion.dart';

final tabReselectProvider = NotifierProvider<TabReselect, ({int index, int count})>(
  TabReselect.new,
);

class TabReselect extends Notifier<({int index, int count})> {
  @override
  ({int index, int count}) build() => (index: -1, count: 0);

  void tap(int index) => state = (index: index, count: state.count + 1);
}

void listenScrollToTop(WidgetRef ref, BuildContext context, int index) {
  ref.listen(tabReselectProvider, (_, next) {
    if (next.index != index || !context.mounted) return;
    final controller = PrimaryScrollController.maybeOf(context);
    if (controller == null || !controller.hasClients) return;
    for (final position in controller.positions) {
      position.animateTo(
        0,
        duration: Motion.of(context, const Duration(milliseconds: 400)),
        curve: Motion.decelerate,
      );
    }
  });
}
