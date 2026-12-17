import 'package:material_ui/material_ui.dart';

void main() => runApp(const MyWatchHistoryApp());

class MyWatchHistoryApp extends StatelessWidget {
  const MyWatchHistoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'My Watch History',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text('My Watch History', style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}
