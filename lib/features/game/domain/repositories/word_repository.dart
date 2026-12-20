import '../../../../core/usecase/usecase.dart';
import '../entities/word_pair.dart';

abstract interface class WordRepository {
  Future<Result<List<WordPair>>> getWordPairs({
    String assetPath = 'assets/words/classic_id.json',
    String? category,
  });

  Future<Result<WordPair>> pickNextPair({
    required Set<String> usedPairIds,
    String assetPath = 'assets/words/classic_id.json',
    String? category,
  });

  Future<Result<List<String>>> getCategories({
    String assetPath = 'assets/words/classic_id.json',
  });
}
