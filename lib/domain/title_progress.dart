class ResumePoint {
  const ResumePoint({required this.seconds, this.season, this.episode});

  factory ResumePoint.fromJson(Map<String, dynamic> json) => ResumePoint(
    seconds: json['seconds'] as int,
    season: json['season'] as int?,
    episode: json['episode'] as int?,
  );

  final int seconds;
  final int? season;
  final int? episode;

  bool isAt(int season, int episode) =>
      this.season == season && this.episode == episode;

  Map<String, dynamic> toJson() => {
    'seconds': seconds,
    if (season != null) 'season': season,
    if (episode != null) 'episode': episode,
  };
}

class TitleProgress {
  const TitleProgress({
    required this.titleId,
    this.episodes = const {},
    this.movieWatched = false,
    this.resume,
    this.saved = false,
    this.dropped = false,
    this.rating = 0,
    this.updatedAt,
  });

  factory TitleProgress.fromJson(String titleId, Map<String, dynamic> json) =>
      TitleProgress(
        titleId: titleId,
        episodes: {for (final e in (json['episodes'] as List<dynamic>?) ?? []) '$e'},
        movieWatched: (json['movieWatched'] as bool?) ?? false,
        resume: json['resume'] == null
            ? null
            : ResumePoint.fromJson(json['resume'] as Map<String, dynamic>),
        saved: (json['saved'] as bool?) ?? false,
        dropped: (json['dropped'] as bool?) ?? false,
        rating: (json['rating'] as int?) ?? 0,
        updatedAt: json['updatedAt'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] as int),
      );

  final String titleId;
  final Set<String> episodes;
  final bool movieWatched;
  final ResumePoint? resume;
  final bool saved;
  final bool dropped;
  final int rating;
  final DateTime? updatedAt;

  static String key(int season, int episode) => '$season:$episode';

  bool hasEpisode(int season, int episode) =>
      episodes.contains(key(season, episode));

  bool get isEmpty =>
      episodes.isEmpty &&
      !movieWatched &&
      resume == null &&
      !saved &&
      !dropped &&
      rating == 0;

  TitleProgress copyWith({
    Set<String>? episodes,
    bool? movieWatched,
    ResumePoint? resume,
    bool clearResume = false,
    bool? saved,
    bool? dropped,
    int? rating,
  }) => TitleProgress(
    titleId: titleId,
    episodes: episodes ?? this.episodes,
    movieWatched: movieWatched ?? this.movieWatched,
    resume: clearResume ? null : (resume ?? this.resume),
    saved: saved ?? this.saved,
    dropped: dropped ?? this.dropped,
    rating: rating ?? this.rating,
    updatedAt: DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'episodes': episodes.toList()..sort(),
    'movieWatched': movieWatched,
    'resume': resume?.toJson(),
    'saved': saved,
    'dropped': dropped,
    'rating': rating,
    'updatedAt': (updatedAt ?? DateTime.now()).millisecondsSinceEpoch,
  };
}
