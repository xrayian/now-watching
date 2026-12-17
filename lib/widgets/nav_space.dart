import 'package:material_ui/material_ui.dart';

double navClearance(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom + 20;

class NavSpacer extends StatelessWidget {
  const NavSpacer({super.key});

  @override
  Widget build(BuildContext context) =>
      SliverToBoxAdapter(child: SizedBox(height: navClearance(context)));
}
