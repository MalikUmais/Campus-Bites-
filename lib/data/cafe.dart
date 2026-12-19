class Cafe {
  const Cafe(
    this.id,
    this.name,
    this.location,
    this.open,
    this.minutes, {
    this.favorite = false,
    this.published = true,
    this.createdAt,
  });

  final String id;
  final String name;
  final String location;
  final bool open;
  final int minutes;
  final bool favorite;
  final bool published;
  final DateTime? createdAt;

  String get initials => id.length <= 2
      ? id
      : name
            .split(RegExp(r'\s+'))
            .where((word) => word.isNotEmpty)
            .take(2)
            .map((word) => String.fromCharCode(word.runes.first).toUpperCase())
            .join();

  Cafe copyWith({String? name, String? location, bool? favorite, bool? open, bool? published}) =>
      Cafe(
        id,
        name ?? this.name,
        location ?? this.location,
        open ?? this.open,
        minutes,
        favorite: favorite ?? this.favorite,
        published: published ?? this.published,
        createdAt: createdAt,
      );
}
