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
    expect(
      ai.answer(spot('lalibela'), 'visitor opinions'),
      contains('Quiet, elegant'),
    );
    expect(ai.answer(spot('lalibela'), 'telephone'), contains('911778899'));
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
      expect(ai.mentionedShop('Is Unity Park Souvenirs open?'), isNull);
      expect(ai.mentionedShop('Is Tomoca Coffee open?')?.id, 'tomoca');
      expect(ai.mentionedShop('Is Tomoca open?')?.id, 'tomoca');
      expect(ai.mentionedShop('coffee in Bole'), isNull);
      spot('lalibela').live = false;
      expect(ai.search('coffee in Bole that accepts M-Pesa'), isEmpty);
    },
  );

  test('open now, weekly hours and midnight agree in local Addis time', () {
    final monday = DateTime.utc(2026, 1, 5, 19);
    expect(ai.search('open now in Piazza', at: monday).single.id, 'hajicafe');
    expect(
      ai.answer(spot('tomoca'), 'Is it open?', at: monday),
      startsWith('Closed now'),
    );
    expect(
      ai.answer(spot('lalibela'), 'Sunday hours', at: monday),
      contains('Sunday: Closed'),
    );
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

  test('answers only use listing data and scope private tips to the owner', () {
    expect(ai.answer(spot('tomoca'), 'Phone number?'), contains('No contact'));
    expect(ai.answer(spot('tomoca'), 'M-Pesa?'), contains('unconfirmed'));
    expect(
      ai.answer(spot('tomoca'), 'Do you deliver?'),
      contains('couldn’t confirm'),
    );
    expect(
      ai.answer(spot('museum'), 'Can I pay by card?'),
      contains('No payment'),
    );
    final s = spot('habesha');
    directory.views[s.id] = 58;
    expect(ai.answer(s, 'show my views'), isNot(contains('58 views')));
    expect(ai.answer(s, 'views', owner: true), contains('58 views'));
    expect(
      ai.answer(s, 'Improve my listing', owner: true),
      contains('2 unanswered'),
    );
    directory.forSpot(s).first.reply = 'Thanks!';
    expect(ai.answer(s, 'tips', owner: true), contains('1 unanswered review.'));
  });

  test('rough notes become an editable draft, preserving manual values', () {
    const notes =
        'Mimi Coffee in Bole, serving espresso and fresh pastries. We accept Telebirr and cash. Call +251 911 223 344.';
    final draft = const ListingDraft().complete(ai, notes);
    expect(draft.name, 'Mimi Coffee');
    expect(draft.area, 'Bole');
    expect(draft.category, 'Coffee');
    expect(
      draft.description,
      'Mimi Coffee serves espresso and fresh pastries.',
    );
    expect(draft.phone, '911223344');
    expect(draft.payments, ['Telebirr', 'Cash']);
    final preserved = const ListingDraft(
      name: 'Sky',
      area: 'Arat Kilo',
      category: 'Hotel',
      phone: '711111111',
      payments: ['M-Pesa'],
      description: 'Current details',
    ).complete(ai, notes);
    expect(preserved.name, 'Sky');
    expect(preserved.description, 'Current details');
    expect(preserved.area, 'Arat Kilo');
    expect(preserved.phone, '711111111');
    expect(preserved.category, 'Hotel');
    expect(preserved.payments, ['M-Pesa']);
    final sparse = const ListingDraft().complete(
      ai,
      'Selam in Gerji, drugstore. No cash.',
    );
    expect(sparse.category, 'Pharmacy');
    expect(sparse.phone, isEmpty);
    expect(sparse.payments, isEmpty);
  });

  test('literal search and structured drafting still work without a model', () {
    final fallback = Directory(directory.prefs);
    final local = fallback.ai;
    expect(local.search('Tomoca').single.id, 'tomoca');
    expect(local.categoryFor('drugstore'), isNull);
    expect(local.answer(spot('tomoca'), 'Hours'), contains('07:00'));
    expect(
      const ListingDraft().complete(local, 'selling hardware').category,
      'Hardware',
    );
    fallback.enableModel(model);
    expect(local.categoryFor('drugstore'), 'Pharmacy');
  });
}
