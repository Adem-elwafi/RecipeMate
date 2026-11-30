import 'package:flutter_test/flutter_test.dart';
import 'package:recipemate/core/models/difficulty.dart';

void main() {
  group('Difficulty', () {
    test('exposes expected values and French labels', () {
      expect(Difficulty.values, const <Difficulty>[
        Difficulty.easy,
        Difficulty.medium,
        Difficulty.hard,
      ]);
      expect(Difficulty.easy.label, 'Facile');
      expect(Difficulty.medium.label, 'Moyen');
      expect(Difficulty.hard.label, 'Difficile');
    });
  });
}
