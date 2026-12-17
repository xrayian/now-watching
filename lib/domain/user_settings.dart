enum SyncRule { furthest, ask, appWins }

class UserSettings {
  const UserSettings({
    this.hideSpoilers = false,
    this.newEpisodeAlerts = true,
    this.tasteDone = false,
    this.dismissed = const {},
    this.recentSearches = const [],
    this.syncRule = SyncRule.furthest,
    this.loaded = false,
  });

  factory UserSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UserSettings(loaded: true);
    return UserSettings(
      hideSpoilers: (json['hideSpoilers'] as bool?) ?? false,
      newEpisodeAlerts: (json['newEpisodeAlerts'] as bool?) ?? true,
      tasteDone: (json['tasteDone'] as bool?) ?? false,
      dismissed: {for (final d in (json['dismissed'] as List<dynamic>?) ?? []) '$d'},
      recentSearches: [
        for (final r in (json['recentSearches'] as List<dynamic>?) ?? []) '$r',
      ],
      syncRule: SyncRule.values.firstWhere(
        (r) => r.name == json['syncRule'],
        orElse: () => SyncRule.furthest,
      ),
      loaded: true,
    );
  }

  final bool hideSpoilers;
  final bool newEpisodeAlerts;
  final bool tasteDone;
  final Set<String> dismissed;
  final List<String> recentSearches;
  final SyncRule syncRule;
  final bool loaded;

  UserSettings copyWith({
    bool? hideSpoilers,
    bool? newEpisodeAlerts,
    bool? tasteDone,
    Set<String>? dismissed,
    List<String>? recentSearches,
    SyncRule? syncRule,
  }) => UserSettings(
    hideSpoilers: hideSpoilers ?? this.hideSpoilers,
    newEpisodeAlerts: newEpisodeAlerts ?? this.newEpisodeAlerts,
    tasteDone: tasteDone ?? this.tasteDone,
    dismissed: dismissed ?? this.dismissed,
    recentSearches: recentSearches ?? this.recentSearches,
    syncRule: syncRule ?? this.syncRule,
    loaded: true,
  );

  Map<String, dynamic> toJson() => {
    'hideSpoilers': hideSpoilers,
    'newEpisodeAlerts': newEpisodeAlerts,
    'tasteDone': tasteDone,
    'dismissed': dismissed.toList(),
    'recentSearches': recentSearches,
    'syncRule': syncRule.name,
  };
}
