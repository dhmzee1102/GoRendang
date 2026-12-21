import 'package:flutter_app/recipe_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RecipeStore.isImportBusy', () {
    test('trusts the code from the function over the status', () {
      expect(RecipeStore.isImportBusy(503, {'code': 'ai_busy'}), isTrue);
      // A permanent failure (e.g. bad API key) comes as 502 + ai_failed.
      expect(RecipeStore.isImportBusy(502, {'code': 'ai_failed'}), isFalse);
      expect(RecipeStore.isImportBusy(500, {'code': 'internal'}), isFalse);
    });

    test('falls back to the status when there is no code', () {
      for (final s in [429, 502, 503, 504]) {
        expect(RecipeStore.isImportBusy(s, null), isTrue, reason: '$s');
        expect(RecipeStore.isImportBusy(s, 'gateway text'), isTrue);
      }
      expect(RecipeStore.isImportBusy(400, null), isFalse);
      expect(RecipeStore.isImportBusy(500, {'error': 'x'}), isFalse);
    });
  });
}
