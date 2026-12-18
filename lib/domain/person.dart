import 'media_title.dart';

enum CreditRole { director, creator, cast }

class CreditPerson {
  const CreditPerson({
    required this.id,
    required this.name,
    required this.role,
    required this.part,
    this.photo,
  });

  final int id;
  final String name;
  final CreditRole role;
  final String part;
  final String? photo;
}

class PersonWork {
  const PersonWork({
    required this.title,
    required this.department,
    required this.role,
    this.genreIds = const [],
    this.episodes = 0,
    this.popularity = 0,
  });

  final MediaTitle title;
  final String department;
  final String role;
  final List<int> genreIds;
  final int episodes;
  final double popularity;

  static const fillerGenres = {10763, 10764, 10767};
  static final _self = RegExp(r'\b(self|himself|herself|themselves)\b', caseSensitive: false);

  bool get isFiller => genreIds.any(fillerGenres.contains) || _self.hasMatch(role);

  bool get isGuestSpot => department == 'Acting' && title.isSeries && episodes > 0 && episodes <= 2;

  double get weight => (title.votes + popularity) * (isGuestSpot ? 0.1 : 1);
}

class Person {
  const Person({
    required this.id,
    required this.name,
    required this.department,
    required this.biography,
    this.photo,
    this.born,
    this.died,
    this.birthplace,
    this.works = const [],
  });

  final int id;
  final String name;
  final String department;
  final String biography;
  final String? photo;
  final String? born;
  final String? died;
  final String? birthplace;
  final List<PersonWork> works;

  String get knownFor => knownForLabel(department);

  String get lifeLabel {
    final from = born == null ? null : formatDay(born!);
    final to = died == null ? null : formatDay(died!);
    final dates = from == null ? null : (to == null ? 'Born $from' : '$from to $to');
    return [?dates, ?birthplace].join(' · ');
  }

  List<PersonWork> popularWorks({int limit = 40}) => rankWorks(works, department: department, limit: limit);
}

class FollowedPerson {
  const FollowedPerson({
    required this.id,
    required this.name,
    required this.department,
    this.photo,
  });

  factory FollowedPerson.of(Person p) =>
      FollowedPerson(id: p.id, name: p.name, department: p.department, photo: p.photo);

  factory FollowedPerson.fromJson(Map<String, dynamic> json) => FollowedPerson(
    id: (json['id'] as num).toInt(),
    name: (json['name'] as String?) ?? '',
    department: (json['department'] as String?) ?? '',
    photo: json['photo'] as String?,
  );

  final int id;
  final String name;
  final String department;
  final String? photo;

  static const _suffixes = {'jr', 'jr.', 'sr', 'sr.', 'ii', 'iii', 'iv'};

  String get shortName {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    while (words.length > 1 && _suffixes.contains(words.last.toLowerCase())) {
      words.removeLast();
    }
    return words.isEmpty ? name : words.last;
  }

  String get fanReason => 'Because you’re a $shortName fan';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'department': department,
    'photo': ?photo,
  };
}

String formatDay(String isoDate) {
  final parts = isoDate.split('-');
  if (parts.length != 3) return isoDate;
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (month == null || day == null || month < 1 || month > 12) return isoDate;
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  return '$day ${months[month - 1]} ${parts[0]}';
}

String knownForLabel(String department) => switch (department) {
  'Acting' => 'Actor',
  'Directing' => 'Director',
  'Writing' => 'Writer',
  'Production' => 'Producer',
  'Sound' => 'Composer',
  'Camera' => 'Cinematographer',
  'Editing' => 'Editor',
  'Creator' => 'Creator',
  '' => 'Film and TV',
  _ => department,
};

List<PersonWork> rankWorks(
  List<PersonWork> works, {
  required String department,
  int limit = 40,
}) {
  final useful = works.where((w) => !w.isFiller).toList();
  final main = useful.where((w) => w.department == department).toList();
  final pool = main.length >= 3 ? main : useful;
  final merged = <String, PersonWork>{};
  for (final w in pool) {
    final had = merged[w.title.id];
    if (had == null) {
      merged[w.title.id] = w;
      continue;
    }
    final roles = {...had.role.split(', '), w.role}.where((r) => r.isNotEmpty);
    merged[w.title.id] = PersonWork(
      title: had.title,
      department: had.department,
      role: roles.join(', '),
      genreIds: had.genreIds,
      episodes: had.episodes > w.episodes ? had.episodes : w.episodes,
      popularity: had.popularity > w.popularity ? had.popularity : w.popularity,
    );
  }
  final ranked = merged.values.toList()..sort((a, b) => b.weight.compareTo(a.weight));
  return ranked.take(limit).toList();
}

List<MediaTitle> fanPicks(
  Person person, {
  required Set<String> skip,
  bool Function(MediaTitle title)? where,
  int limit = 15,
}) => [
  for (final w in person.popularWorks())
    if (!skip.contains(w.title.id) && (where?.call(w.title) ?? true)) w.title,
].take(limit).toList();
