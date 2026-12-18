import 'person.dart';

enum SyncRule { furthest, ask, appWins }

class UserSettings {
  const UserSettings({
    this.hideSpoilers = false,
    this.newEpisodeAlerts = true,
    this.tasteDone = false,
    this.dismissed = const {},
    this.recentSearches = const [],
    this.syncRule = SyncRule.furthest,
    this.avatar = '',
    this.accent = '',
    this.fans = const [],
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
      avatar: (json['avatar'] as String?) ?? '',
      accent: (json['accent'] as String?) ?? '',
      fans: [
        for (final f in (json['fans'] as List<dynamic>?) ?? [])
          if (f is Map && f['id'] is num) FollowedPerson.fromJson(Map<String, dynamic>.from(f)),
      ],
      loaded: true,
    );
  }

  final bool hideSpoilers;
  final bool newEpisodeAlerts;
  final bool tasteDone;
  final Set<String> dismissed;
  final List<String> recentSearches;
  final SyncRule syncRule;
  final String avatar;
  final String accent;
  final List<FollowedPerson> fans;
  final bool loaded;

  bool isFanOf(int personId) => fans.any((f) => f.id == personId);

  UserSettings copyWith({
    bool? hideSpoilers,
    bool? newEpisodeAlerts,
    bool? tasteDone,
    Set<String>? dismissed,
    List<String>? recentSearches,
    SyncRule? syncRule,
    String? avatar,
    String? accent,
    List<FollowedPerson>? fans,
  }) => UserSettings(
    hideSpoilers: hideSpoilers ?? this.hideSpoilers,
    newEpisodeAlerts: newEpisodeAlerts ?? this.newEpisodeAlerts,
    tasteDone: tasteDone ?? this.tasteDone,
    dismissed: dismissed ?? this.dismissed,
    recentSearches: recentSearches ?? this.recentSearches,
    syncRule: syncRule ?? this.syncRule,
    avatar: avatar ?? this.avatar,
    accent: accent ?? this.accent,
    fans: fans ?? this.fans,
    loaded: true,
  );

  Map<String, dynamic> toJson() => {
    'hideSpoilers': hideSpoilers,
    'newEpisodeAlerts': newEpisodeAlerts,
    'tasteDone': tasteDone,
    'dismissed': dismissed.toList(),
    'recentSearches': recentSearches,
    'syncRule': syncRule.name,
    'avatar': avatar,
    'accent': accent,
    'fans': [for (final f in fans) f.toJson()],
  };
}
