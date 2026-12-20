import 'package:ethio_spots/directory.dart';
import 'package:ethio_spots/embeddings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Embeddings model;
  late Directory directory;
  late ShopAI ai;
  setUpAll(() async => model = await Embeddings.load());
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = Directory(await SharedPreferences.getInstance(), model: model);
    ai = directory.ai;
  });

  Spot spot(String id) => directory.spots.singleWhere((s) => s.id == id);

  test('real embeddings match concepts without literal or alias hits', () {
    expect(ai.search('an outdoor walk').first.id, 'entoto');
    expect(ai.search('a bite to eat').first.category, 'Dining');
    expect(ai.categoryFor('drugstore'), 'Pharmacy');
    expect(ai.search('zzzzzzzzz'), isEmpty);
  });

  test(
    'area, payments, visibility and UI filters constrain semantic matches',
    () {
      expect(
        ai.search('quiet coffee in Bole that takes M-Pesa').single.id,
        'lalibela',
      );
      expect(ai.search('coffee in Bole with CBE Birr'), isEmpty);
      expect(ai.search('coffee', category: 'Hardware'), isEmpty);
      expect(ai.search('ቡና').first.category, 'Coffee');
      expect(ai.search('buna').first.category, 'Coffee');
      directory.saved.addAll(['tomoca', 'souvenirs']);
      expect(ai.search('coffee', sort: 2).single.id, 'tomoca');
      expect(ai.search('saved').single.id, 'tomoca');
      expect(
        ai.search('souvenirs').map((s) => s.id),
        isNot(contains('souvenirs')),
      );
      spot('lalibela').live = false;
      expect(ai.search('coffee in Bole that accepts M-Pesa'), isEmpty);
    },
  );

  test('open now and midnight agree in local Addis time', () {
    final monday = DateTime.utc(2026, 1, 5, 19);
    expect(ai.search('open now in Piazza', at: monday).single.id, 'hajicafe');
    final late = Spot(
      'late',
      'Late',
      'Dining',
      'Bole',
      '',
      0,
      hours: ['20:00–02:00', ...List.filled(6, 'Closed')],
    );
    expect(openNow(late, at: monday.add(const Duration(hours: 6))), isTrue);
    expect(openNow(late, at: monday.add(const Duration(hours: 7))), isFalse);
  });

  test('literal search works before loading the model', () {
    final fallback = Directory(directory.prefs);
    final local = fallback.ai;
    expect(local.search('Tomoca').single.id, 'tomoca');
    expect(local.categoryFor('drugstore'), isNull);
    fallback.enableModel(model);
    expect(local.categoryFor('drugstore'), 'Pharmacy');
  });
}
