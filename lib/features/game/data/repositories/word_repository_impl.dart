import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/word_pair.dart';
import '../../domain/repositories/word_repository.dart';
import '../datasources/local_word_datasource.dart';

class WordRepositoryImpl implements WordRepository {
  final LocalWordDataSource _dataSource;
  final Random _random;

  WordRepositoryImpl(this._dataSource, {Random? random})
    : _random = random ?? Random();

  @override
  Future<Result<List<WordPair>>> getWordPairs({
    String assetPath = 'assets/words/classic_id.json',
    String? category,
  }) async {
    try {
      final pairs = await _dataSource.loadWordPairs(assetPath);
      final normalizedCategory = category?.trim().toLowerCase();

      if (normalizedCategory == null ||
          normalizedCategory.isEmpty ||
          normalizedCategory == 'semua') {
        return Success(pairs);
      }

      final filtered = pairs
          .where((p) => p.category.trim().toLowerCase() == normalizedCategory)
          .toList(growable: false);

      if (filtered.isEmpty) {
        return FailureResult(
          AssetFailure(
            'Tidak ada pasangan kata untuk kategori "${category!.trim()}".',
          ),
        );
      }

      return Success(filtered);
    } on FlutterError catch (e) {
      return FailureResult(
        AssetFailure('Gagal memuat aset kata: ${e.message}'),
      );
    } on FormatException catch (e) {
      return FailureResult(
        AssetFailure('Format JSON kata tidak valid: ${e.message}'),
      );
    } catch (e) {
      return FailureResult(
        AssetFailure('Kesalahan tak terduga saat memuat kata: $e'),
      );
    }
  }

  @override
  Future<Result<WordPair>> pickNextPair({
    required Set<String> usedPairIds,
    String assetPath = 'assets/words/classic_id.json',
    String? category,
  }) async {
    final pairsResult = await getWordPairs(
      assetPath: assetPath,
      category: category,
    );

    return switch (pairsResult) {
      FailureResult(:final failure) => FailureResult(failure),
      Success(:final data) => _selectPair(data, usedPairIds),
    };
  }

  Result<WordPair> _selectPair(List<WordPair> pairs, Set<String> usedPairIds) {
    if (pairs.isEmpty) {
      return const FailureResult(AssetFailure('Bank kata kosong.'));
    }

    final unused = pairs
        .where((pair) => !usedPairIds.contains(pair.id))
        .toList();
    final pool = unused.isNotEmpty ? unused : pairs;
    final picked = pool[_random.nextInt(pool.length)];

    return Success(picked);
  }

  @override
  Future<Result<List<String>>> getCategories({
    String assetPath = 'assets/words/classic_id.json',
  }) async {
    try {
      final pairs = await _dataSource.loadWordPairs(assetPath);
      final seen = <String>{};
      final categories = <String>[];

      for (final pair in pairs) {
        final category = pair.category.trim();
        if (category.isEmpty) continue;
        if (seen.add(category)) {
          categories.add(category);
        }
      }

      return Success(categories);
    } on FlutterError catch (e) {
      return FailureResult(
        AssetFailure('Gagal memuat aset kategori: ${e.message}'),
      );
    } on FormatException catch (e) {
      return FailureResult(
        AssetFailure('Format JSON kata tidak valid: ${e.message}'),
      );
    } catch (e) {
      return FailureResult(
        AssetFailure('Kesalahan tak terduga saat memuat kategori: $e'),
      );
    }
  }
}
