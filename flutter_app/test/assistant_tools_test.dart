import 'dart:convert';

import 'package:ethio_spots/ai_api.dart';
import 'package:ethio_spots/directory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';

Payload call(String name, Payload args) => {'name': name, 'arguments': args};

void main() {
  late Directory d;
  late List<Payload> calls;
  late List<dynamic> results;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    results = [];
    d = Directory(
      await SharedPreferences.getInstance(),
      api: fakeApi((request) {
        if (!request.containsKey('toolResults')) return {'toolCalls': calls};
        results = request['toolResults'];
        return {
          'answer': 'Result',
          'shopIds': ['distant', 'souvenirs', 'lalibela'],
        };
      }),
    )..configureAi(firebase);
  });

  test(
    'directory tools search beyond the initial snapshot and ground results',
    () async {
      for (var i = 0; i < 45; i++) {
        d.spots.add(Spot('$i', 'Cafe $i', 'Coffee', 'Bole', '', 0));
      }
      d.spots.add(
        Spot('distant', 'Arboreal', 'Shopping', 'Bole', 'Handmade baskets', 1),
      );
      calls = [
        call('search_shops', {'query': 'Arboreal'}),
        call('get_shop_details', {'shopId': 'lalibela'}),
        call('get_shop_reviews', {'shopId': 'tomoca'}),
        call('compare_shops', {
          'shopIds': ['tomoca', 'lalibela'],
        }),
        call('get_directions', {'shopId': 'lalibela'}),
      ];
      final turn = await d.assistant.chat('Can you compare these places?');
      expect(results[0]['result']['shops'].first['id'], 'distant');
      expect(results[1]['result']['phone'], '+251911778899');
      expect(results[2]['result']['reviews'].first['text'], contains('coffee'));
      expect(results[3]['result']['shops'], hasLength(2));
      expect(turn.directions.keys.single.id, 'lalibela');
      expect(turn.matches.map((s) => s.id), ['distant', 'lalibela']);
      expect(jsonEncode(results), isNot(contains('ownerName')));
    },
  );

  test(
    'directions allow a public named start only in Explore and keep pins private',
    () async {
      calls = [
        call('get_directions', {'shopId': 'tomoca', 'fromShopId': 'museum'}),
      ];
      final turn = await d.assistant.chat(
        'Museum to Tomoca',
        origin: const MapPoint(9.123, 38.456),
      );
      final entry = turn.directions.entries.single;
      expect(entry.key.id, 'tomoca');
      expect(entry.value!.id, 'museum');
      expect(results.single['result']['from'], 'National Museum');
      expect(jsonEncode(results), isNot(contains('9.123')));
      expect(jsonEncode(results), isNot(contains('9.0363')));
      expect(
        (await d.assistant.chat('from museum', shop: entry.key)).directions,
        isEmpty,
      );
      calls = [
        call('get_directions', {'shopId': 'tomoca', 'fromShopId': 'souvenirs'}),
      ];
      expect((await d.assistant.chat('hidden start')).directions, isEmpty);
    },
  );

  test(
    'nearby waits for a pin and uses local straight-line distances',
    () async {
      calls = [
        call('find_nearby_shops', {'radiusKm': 1, 'query': 'coffee'}),
      ];
      expect((await d.assistant.chat('nearby')).needsPin, isTrue);
      final turn = await d.assistant.chat(
        'nearby',
        origin: const MapPoint(9.0412, 38.7440),
      );
      expect(results.single['result']['shops'].first['id'], 'tomoca');
      expect(turn.distances.containsKey('lalibela'), isFalse);
      expect(turn.distances['tomoca'], closeTo(0.801, 0.01));
      expect(jsonEncode(results), isNot(contains('9.0412')));
      calls = [
        call('find_nearby_shops', {'nearShopId': 'tomoca', 'radiusKm': 0.2}),
      ];
      await d.assistant.chat('near Tomoca');
      expect(results.single['result']['shops'], isEmpty);
    },
  );

  test(
    'unknown, hidden, malformed and unauthorized calls never change data',
    () async {
      final count = d.spots.length;
      calls = [
        call('create_shop', {'name': 'bad'}),
        call('get_shop_details', {'shopId': 'souvenirs'}),
        call('get_directions', {
          'shopId': 'lalibela',
          'url': 'https://example.org',
        }),
        call('delete_shop', {}),
        call('get_shop_reviews', {'shopId': 'tomoca', 'offset': -1}),
      ];
      final turn = await d.assistant.chat('what can I do?');
      for (final result in results) {
        expect(result['result']['error'], isNotNull);
      }
      expect(turn.proposal, isNull);
      expect(turn.directions, isEmpty);
      expect(d.spots.length, count);
      calls = [
        call('get_shop_details', {'shopId': 'tomoca'}),
      ];
      await d.assistant.chat('phone', shop: d.shops.first);
      expect(results.single['result']['error'], isNotNull);
    },
  );

  test('owner drafts never modify data before approval', () async {
    final s = d.shops.first;
    final count = d.spots.length;
    Future<ChatTurn> run() => d.assistant.chat('update', shop: s, owner: true);
    calls = [
      call('create_shop', {'name': 'Test', 'category': 'Dining'}),
    ];
    final create = (await run()).proposal as ShopProposal;
    expect(create.original, isNull);
    expect(create.fields.name, 'Test');
    expect(d.spots.length, count);
    calls = [
      call('update_shop', {
        'shopId': s.id,
        'payments': ['M-Pesa'],
      }),
    ];
    final patch = (await run()).proposal as ShopProposal;
    expect(patch.fields.payments, ['M-Pesa']);
    expect(s.payments, isNot(['M-Pesa']));
    calls = [
      call('reply_to_review', {
        'reviewId': 'r1',
        'reply': 'Thanks',
        'shopId': s.id,
      }),
    ];
    final proposed = (await run()).proposal as ReplyProposal;
    expect(proposed.review.reply, isEmpty);
    expect(proposed.isCurrent(d), isTrue);
    proposed.review.reply = 'Different reply';
    expect(proposed.isCurrent(d), isFalse);
    calls = [
      call('update_shop', {'shopId': d.shops.last.id, 'area': 'wrong shop'}),
    ];
    expect((await run()).proposal, isNull);
    calls = [
      call('update_shop', {'shopId': s.id, 'phone': '911111111'}),
    ];
    expect((await run()).proposal, isNull);
  });

  for (final provider in [AiProvider.gemini, AiProvider.openAI]) {
    test(
      '${provider.label} returns native call results to the same conversation',
      () async {
        var round = 0;
        final gemini = provider == AiProvider.gemini;
        const text = '{"answer":"It is in Bole.","shopIds":["lalibela"]}';
        final api = AiApi(
          createClient: () => MockClient((request) async {
            final body = jsonDecode(utf8.decode(request.bodyBytes));
            expect(jsonEncode(body['tools']), contains('get_shop_details'));
            final first = round++ == 0;
            if (!first) {
              if (gemini) {
                expect(
                  body['contents'][1]['parts'][0]['thoughtSignature'],
                  'keep-this',
                );
                expect(
                  body['contents']
                      .last['parts']
                      .single['functionResponse']['response']['area'],
                  'Bole',
                );
              } else {
                expect(body['messages'].last['tool_call_id'], 'tool_1');
                expect(
                  jsonDecode(body['messages'].last['content'])['area'],
                  'Bole',
                );
              }
            }
            final reply = gemini
                ? {
                    'candidates': [
                      {
                        'content': {
                          'role': 'model',
                          'parts': [
                            first
                                ? {
                                    'functionCall': {
                                      'name': 'get_shop_details',
                                      'args': {'shopId': 'lalibela'},
                                    },
                                    'thoughtSignature': 'keep-this',
                                  }
                                : {'text': text},
                          ],
                        },
                      },
                    ],
                  }
                : {
                    'choices': [
                      {
                        'message': first
                            ? {
                                'role': 'assistant',
                                'tool_calls': [
                                  {
                                    'id': 'tool_1',
                                    'type': 'function',
                                    'function': {
                                      'name': 'get_shop_details',
                                      'arguments': '{"shopId":"lalibela"}',
                                    },
                                  },
                                ],
                              }
                            : {'role': 'assistant', 'content': text},
                      },
                    ],
                  };
            return http.Response.bytes(utf8.encode(jsonEncode(reply)), 200);
          }),
        );
        final directory = Directory(d.prefs, api: api)
          ..configureAi(
            AiConnection(
              provider: provider,
              model: provider.defaultModel,
              key: 'test-key',
            ),
          );
        final turn = await directory.assistant.chat('Where is Lalibela Cafe?');
        expect(turn.matches.single.id, 'lalibela');
        expect(round, 2);
      },
    );
  }
  test('recursive tool requests stop after three batches', () async {
    int count = 0;
    final directory = Directory(
      d.prefs,
      api: fakeApi((_) {
        count++;
        return {
          'toolCalls': [
            call('get_shop_details', {'shopId': 'tomoca'}),
          ],
        };
      }),
    )..configureAi(firebase);
    await expectLater(
      directory.assistant.chat('repeat'),
      throwsA(isA<AiError>()),
    );
    expect(count, 4);
  });

  test('compatible gateway can fall back to JSON tool calls', () async {
    var attempts = 0;
    final api = AiApi(
      createClient: () => MockClient((request) async {
        final body = jsonDecode(utf8.decode(request.bodyBytes));
        attempts++;
        if (attempts == 1) {
          expect(body['tools'], isNotEmpty);
          return http.Response('tools unsupported', 400);
        }
        expect(body.containsKey('tools'), isFalse);
        expect(body['messages'].first['content'], contains('get_shop_details'));
        if (attempts == 3) {
          final results = jsonDecode(
            body['messages'].last['content'],
          )['toolResults'];
          expect(results.single['result']['name'], 'Tomoca Coffee');
        }
        final result = attempts == 2
            ? {
                'toolCalls': [
                  call('get_shop_details', {'shopId': 'tomoca'}),
                ],
              }
            : {
                'answer': 'Tomoca Coffee is in Piazza.',
                'shopIds': ['tomoca'],
              };
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': jsonEncode(result)},
              },
            ],
          }),
          200,
        );
      }),
    );
    final directory = Directory(d.prefs, api: api)
      ..configureAi(
        OpenAiServer(
          'https://example.org/api/v1',
          'token',
        ).selectModel('model'),
      );
    final turn = await directory.assistant.chat('Where is Tomoca Coffee?');
    expect(attempts, 3);
    expect(turn.matches.single.id, 'tomoca');
  });
}
