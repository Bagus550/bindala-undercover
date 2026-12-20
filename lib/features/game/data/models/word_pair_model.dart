import '../../domain/entities/word_pair.dart';

class WordPairModel extends WordPair {
  const WordPairModel({
    required super.id,
    required super.category,
    required super.civilian,
    required super.undercover,
  });

  factory WordPairModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String? ?? '').trim();
    final category = (json['category'] as String? ?? 'Umum').trim();
    final civilian = (json['civilian'] as String? ?? '').trim();
    final undercover = (json['undercover'] as String? ?? '').trim();

    if (id.isEmpty || civilian.isEmpty || undercover.isEmpty) {
      throw const FormatException('WordPair JSON tidak lengkap.');
    }

    return WordPairModel(
      id: id,
      category: category.isEmpty ? 'Umum' : category,
      civilian: civilian,
      undercover: undercover,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'civilian': civilian,
      'undercover': undercover,
    };
  }
}
