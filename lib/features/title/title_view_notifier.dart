import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TitleTab { episodes, similar, details }

class TitleViewState {
  const TitleViewState({this.tab, this.season});

  final TitleTab? tab;
  final int? season;
}

final titleViewProvider =
    NotifierProvider.autoDispose.family<TitleViewNotifier, TitleViewState, String>(
      TitleViewNotifier.new,
    );

class TitleViewNotifier extends Notifier<TitleViewState> {
  TitleViewNotifier(this.id);

  final String id;

  @override
  TitleViewState build() => const TitleViewState();

  void selectTab(TitleTab tab) => state = TitleViewState(tab: tab, season: state.season);

  void selectSeason(int season) => state = TitleViewState(tab: state.tab, season: season);
}
