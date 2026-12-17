import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.black,
      body: Center(
        child: Text(
          'My Watch History',
          style: AppTheme.display(28).copyWith(color: Palette.accent),
        ),
      ),
    );
  }
}
