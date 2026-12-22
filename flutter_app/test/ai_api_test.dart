import 'dart:convert';

import 'package:ethio_spots/ai_api.dart';
import 'package:ethio_spots/directory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

import 'fake_api.dart';

void main() {
  late Directory d;
  late List<Payload> requests;
  late Payload response;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    requests = [];
    response = {
      'answer': 'Here is a match.',
      'shopIds': ['tomoca'],
    };
    final api = fakeApi((payload) {
      requests.add(payload);
      return response;
    });
    d = Directory(await SharedPreferences.getInstance(), api: api);
  });

  test(
    'Only instructions and task data are sent to the authenticated function',
    () async {
      final api = AiApi(
        invokeEdge: (body) async {
          expect(body.keys, unorderedEquals(['instructions', 'input']));
          expect(body['input'], {'task': 'explore', 'question': 'ቡና'});
          return {'answer': 'አዲስ'};
        },
      );
      final reply = await api.request(AiTask.explore, {'question': 'ቡና'});
      expect(reply['answer'], 'አዲስ');
    },
  );

  test(
    'Missing function falls back only for discovery and recovers without setup',
    () async {
      var ready = false;
      final app = Directory(
        d.prefs,
        api: AiApi(
          invokeEdge: (_) async {
            if (!ready) throw const FunctionException(status: 503);
            return {'answer': 'Online'};
          },
        ),
      );
      final fallback = await app.assistant.chat('phone repair in Sebeta');
      expect(fallback.matches.single.id, 'sebeta-screen');
      expect(fallback.answer, contains('AI is unavailable'));
      await expectLater(
        app.assistant.draft('notes', const ListingDraft()),
        throwsA(AiError.unavailable),
      );
      await expectLater(
        app.assistant.chat('reviews', shop: app.shops.first, owner: true),
        throwsA(AiError.unavailable),
      );
      ready = true;
      expect((await app.assistant.chat('coffee')).answer, 'Online');
    },
  );

  test(
    'Explore sends current public data, remembers follow-ups, filters cards',
    () async {
      d.accountPhone = 'private-user';
      d.profile = 'private-profile';
      d.spots.add(
        Spot(
          'new',
          'New shop',
          'Coffee',
          'Bole',
          'Fresh roast',
          0,
          ownerName: 'private-owner',
          image: 'private-image',
        ),
      );
      d.reviews.add(
        Review(
          'new',
          'private-author',
          4,
          'Nice espresso',
          photo: 'private-photo',
        ),
      );
      response = {
        'answer': 'New shop.',
        'shopIds': ['new', 'ghost', 'new', 'souvenirs'],
      };
      final turn = await d.assistant.chat('Got any new cafes?');
      expect(turn.matches.single.id, 'new');
      final body = requests.single;
      expect(body['task'], 'explore');
      expect(jsonEncode(body), isNot(contains('private-')));
      expect(jsonEncode(body), isNot(contains('souvenirs')));
      expect(jsonEncode(body), isNot(contains('viewsOnDevice')));
      expect(jsonEncode(body), contains('Nice espresso'));
      await d.assistant.chat('What about hours?', history: [turn]);
      expect(requests.last['history'].single, turn.toJson());
      d.spots.last.live = false;
      expect((await d.assistant.chat('New shop')).matches, isEmpty);
      expect(jsonEncode(requests.last), isNot(contains('Fresh roast')));
    },
  );

  test('customer and owner scope are limited to the selected shop', () async {
    final hidden = d.shops.firstWhere((s) => !s.live);
    final live = d.spots.first;
    await expectLater(
      d.assistant.chat('where?', shop: hidden),
      throwsA(isA<AiError>()),
    );
    await expectLater(
      d.assistant.chat('views?', shop: live, owner: true),
      throwsA(isA<AiError>()),
    );
    expect(requests, isEmpty);
    await d.assistant.chat('Hours?', shop: live);
    expect(requests.single['task'], 'shop');
    expect(requests.single['shops'].single['id'], live.id);
    expect(requests.single['shops'].single['viewsOnDevice'], isNull);
    d.views[hidden.id] = 86;
    await d.assistant.chat('views?', shop: hidden, owner: true);
    expect(requests.last['task'], 'owner');
    expect(requests.last['shops'].single['viewsOnDevice'], 86);
    expect(requests.last['shops'].single['visible'], false);
  });

  test(
    'draft uses the API and protects existing values and contact numbers',
    () async {
      const existing = ListingDraft(
        name: 'My shop',
        phone: '911222333',
        payments: ['Cash'],
      );
      response = {
        'name': 'New name',
        'description': 'A suggested summary',
        'category': 'Invalid',
        'phone': '911888999',
        'payments': ['Telebirr', 'Bad'],
      };
      final draft = await d.assistant.draft('A shop for gifts', existing);
      expect(requests.single['task'], 'draft');
      expect(requests.single.containsKey('shops'), isFalse);
      expect(jsonEncode(requests.single), isNot(contains('911222333')));
      expect(draft.name, 'My shop');
      expect(draft.description, 'A suggested summary');
      expect(draft.category, isEmpty);
      expect(draft.phone, '911222333');
      expect(draft.payments, ['Cash']);
      final sparse = await d.assistant.draft('gifts', const ListingDraft());
      expect(sparse.phone, isEmpty);
      expect(sparse.payments, ['Telebirr']);
      final supplied = await d.assistant.draft(
        'gifts +251 911 888 999',
        const ListingDraft(),
      );
      expect(supplied.phone, '911888999');
      response = {'name': 42};
      await expectLater(
        d.assistant.draft('notes', existing),
        throwsA(isA<AiError>()),
      );
    },
  );

  test(
    'handles API failures without exposing response bodies or keys',
    () async {
      for (final status in [200, 401, 429, 503]) {
        final api = AiApi(
          invokeEdge: (_) async {
            if (status == 200) return 'server-secret';
            throw FunctionException(status: status, details: 'server-secret');
          },
        );
        await expectLater(
          api.request(AiTask.explore, {}),
          throwsA(
            isA<AiError>().having(
              (e) => e.message,
              'safe message',
              isNot(contains('server-secret')),
            ),
          ),
        );
      }
      response = {'answer': false};
      await expectLater(d.assistant.chat('coffee'), throwsA(isA<AiError>()));
    },
  );
}
