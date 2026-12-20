class WordPair {
  final String id;
  final String category;
  final String civilian;
  final String undercover;

  const WordPair({
    required this.id,
    required this.category,
    required this.civilian,
    required this.undercover,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WordPair &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          category == other.category &&
          civilian == other.civilian &&
          undercover == other.undercover;

  @override
  int get hashCode => Object.hash(id, category, civilian, undercover);
}
