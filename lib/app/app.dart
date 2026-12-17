import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/catalog_providers.dart';
import '../state/library_notifier.dart';
import '../state/settings_notifier.dart';
import 'palette.dart';
import 'router.dart';
import 'theme.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  late final AppLifecycleListener _lifecycle;
  late ThemeData _theme = AppTheme.build();
  String _accent = Palette.scheme.id;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _flush,
      onPause: _flush,
      onResume: _resume,
    );
  }

  void _flush() => unawaited(ref.read(libraryProvider.notifier).flush());

  void _resume() {
    SystemChrome.setSystemUIOverlayStyle(AppTheme.overlayStyle);
    ref.invalidate(trendingProvider);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _applyAccent(String id) {
    final scheme = AccentScheme.byId(id);
    if (scheme.id == _accent) return;
    _accent = scheme.id;
    Palette.use(scheme);
    _theme = AppTheme.build();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void mark(Element e) {
        e.markNeedsBuild();
        e.visitChildren(mark);
      }

      WidgetsBinding.instance.rootElement?.visitChildren(mark);
    });
  }

  @override
  Widget build(BuildContext context) {
    _applyAccent(ref.watch(settingsProvider.select((s) => s.accent)));
    return MaterialApp.router(
      title: 'My Watch History',
      debugShowCheckedModeBanner: false,
      theme: _theme,
      darkTheme: _theme,
      themeMode: ThemeMode.dark,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.overlayStyle,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
