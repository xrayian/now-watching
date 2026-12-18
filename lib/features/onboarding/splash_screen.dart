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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Palette.brand,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'now',
                  style: AppTheme.display(
                    22,
                    weight: FontWeight.w500,
                  ).copyWith(color: Palette.brand),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Watching',
              style: AppTheme.display(38, spacing: -0.8),
            ),
          ],
        ),
      ),
    );
  }
}
