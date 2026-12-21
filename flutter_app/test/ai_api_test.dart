import 'dart:convert';

import 'package:ethio_spots/ai_api.dart';
import 'package:ethio_spots/directory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    d = Directory(await SharedPreferences.getInstance(), api: api)
      ..configureAi(firebase);
  });

  for (final provider in AiProvider.values) {
    test(
      '${provider.label} sends the expected envelope and keeps credentials isolated',
      () async {
        const testKey = 'test-only-token';
        final config = AiConnection(
          provider: provider,
          model: 'flash-123',
          key: testKey,
          url: 'https://example.org/function',
        );
        final api = AiApi(
          invokeEdge: (body) async {
            expect(provider, AiProvider.supabase);
            expect(body['input'], {'task': 'explore', 'question': 'ቡና'});
            expect(body.toString(), isNot(contains(testKey)));
            return {'answer': 'አዲስ'};
          },
          createClient: () => MockClient((request) async {
            expect(request.method, 'POST');
            expect(request.url.toString(), isNot(contains(testKey)));
            expect(request.body, isNot(contains(testKey)));
            final payload = jsonDecode(utf8.decode(request.bodyBytes));
            final input = {'task': 'explore', 'question': 'ቡና'};
            const output = {'answer': 'አዲስ'};
            final content = jsonEncode(output);
            final Object result;
            switch (provider) {
              case AiProvider.gemini:
                expect(
                  request.url.toString(),
                  'https://generativelanguage.googleapis.com/v1beta/models/flash-123:generateContent',
                );
                expect(request.headers['x-goog-api-key'], testKey);
                expect(
                  jsonDecode(payload['contents'][0]['parts'][0]['text']),
                  input,
                );
                result = {
                  'candidates': [
                    {
                      'content': {
                        'parts': [
                          {'text': content},
                        ],
                      },
                    },
                  ],
                };
              case AiProvider.openAI:
                expect(
                  request.url.toString(),
                  'https://api.openai.com/v1/chat/completions',
                );
                expect(request.headers['Authorization'], 'Bearer $testKey');
                expect(payload['model'], 'flash-123');
                expect(jsonDecode(payload['messages'][1]['content']), input);
                result = {
                  'choices': [
                    {
                      'message': {'content': content},
                    },
                  ],
                };
              case AiProvider.supabase:
                fail('Supabase uses its authenticated SDK transport');
              case AiProvider.firebase:
                expect(request.url.toString(), 'https://example.org/function');
                expect(request.headers.toString(), isNot(contains(testKey)));
                expect(payload, input);
                result = output;
            }
            return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
          }),
        );
        final reply = await api.request(config, AiTask.explore, {
          'question': 'ቡና',
        });
        expect(reply['answer'], 'አዲስ');
      },
    );
  }

  test(
    'the connection test sends no directory data, keys never persist',
    () async {
      response = {'ok': true};
      await d.api.test(firebase);
      expect(requests.single, {'task': 'test'});
      d.configureAi(
        AiConnection(
          provider: AiProvider.gemini,
          model: 'gemini',
          key: 'sample-secret',
        ),
      );
      await d.persist();
      expect(
        d.prefs.getString('directory.v1'),
        isNot(contains('sample-secret')),
      );
      expect(Directory(d.prefs).connection, isNull);
      d.signOut();
      expect(d.connection, isNull);
      await expectLater(
        d.assistant.chat('find coffee'),
        throwsA(isA<AiError>()),
      );
      expect(requests, hasLength(1));
      for (final url in [
        'http://example.org',
        'https://x:y@example.org',
        'https://example.org/?key=secret',
      ]) {
        expect(
          () => AiConnection(provider: AiProvider.firebase, url: url),
          throwsA(isA<AiError>()),
        );
      }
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
          createClient: () =>
              MockClient((_) async => http.Response('server-secret', status)),
        );
        await expectLater(
          api.test(firebase),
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
