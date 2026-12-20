import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Static Model2Vec embeddings. See tool/pack_embeddings.py for the file format.
class Embeddings {
  static const dimensions = 64;
  final Map<String, int> _vocab;
  final Float32List _scales;
  final Int8List _rows;

  Embeddings._(this._vocab, this._scales, this._rows);

  static Future<Embeddings> load() async {
    final words = (await rootBundle.loadString('assets/vocab.txt')).split('\n');
    final bytes = await rootBundle.load('assets/potion.bin');
    if (bytes.lengthInBytes != words.length * (4 + dimensions)) {
      throw const FormatException('Invalid embedding table');
    }
    return Embeddings._(
      {for (var i = 0; i < words.length; i++) words[i]: i},
      Float32List.view(bytes.buffer, bytes.offsetInBytes, words.length),
      Int8List.view(
        bytes.buffer,
        bytes.offsetInBytes + words.length * 4,
        words.length * dimensions,
      ),
    );
  }

  // Greedy WordPiece segmentation. An unknown word contributes no fragments.
  List<int> _pieces(String word) {
    if (word.length > 100) return const [];
    final ids = <int>[];
    var start = 0;
    while (start < word.length) {
      var end = word.length;
      while (end > start) {
        final piece = word.substring(start, end);
        final id = _vocab[start == 0 ? piece : '##$piece'];
        if (id != null) {
          ids.add(id);
          break;
        }
        end--;
      }
      if (end == start) return const [];
      start = end;
    }
    return ids;
  }

  Float32List encode(String text) {
    final result = Float32List(dimensions);
    for (final match in RegExp(
      '[a-z0-9]+',
    ).allMatches(text.toLowerCase()).take(128)) {
      for (final id in _pieces(match[0]!)) {
        final offset = id * dimensions;
        for (var i = 0; i < dimensions; i++) {
          result[i] += _scales[id] * _rows[offset + i];
        }
      }
    }
    final norm = math.sqrt(similarity(result, result));
    if (norm > 0) {
      for (var i = 0; i < dimensions; i++) {
        result[i] /= norm;
      }
    }
    return result;
  }

  static double similarity(Float32List a, Float32List b) {
    double dot = 0;
    for (var i = 0; i < dimensions; i++) {
      dot += a[i] * b[i];
    }
    return dot;
  }
}
