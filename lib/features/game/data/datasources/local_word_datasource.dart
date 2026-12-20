import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/word_pair_model.dart';

abstract interface class LocalWordDataSource {
  Future<List<WordPairModel>> loadWordPairs(String assetPath);
}

class AssetWordDataSource implements LocalWordDataSource {
  final AssetBundle _bundle;
  final Map<String, List<WordPairModel>> _cache = {};

  AssetWordDataSource({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  @override
  Future<List<WordPairModel>> loadWordPairs(String assetPath) async {
    final cached = _cache[assetPath];
    if (cached != null) {
      return cached;
    }

    final rawJson = await _bundle.loadString(assetPath);
    final decoded = jsonDecode(rawJson);

    final List<dynamic> rawItems;
    if (decoded is List<dynamic>) {
      rawItems = decoded;
    } else if (decoded is Map<String, dynamic> &&
        decoded['pairs'] is List<dynamic>) {
      rawItems = decoded['pairs'] as List<dynamic>;
    } else {
      throw const FormatException(
        'Struktur JSON kata harus berupa array atau objek dengan key "pairs".',
      );
    }

    final pairs = rawItems
        .map((item) => WordPairModel.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);

    if (pairs.isEmpty) {
      throw const FormatException('Daftar pasangan kata di JSON kosong.');
    }

    _cache[assetPath] = pairs;
    return pairs;
  }
}
