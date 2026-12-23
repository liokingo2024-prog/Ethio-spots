import 'dart:convert';

import 'package:ethio_spots/ai_api.dart';
import 'package:ethio_spots/directory.dart';
import 'package:flutter_test/flutter_test.dart';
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
    );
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

  test(
    'Supabase receives scoped tool definitions and cumulative results',
    () async {
      var round = 0;
      final api = AiApi(
        invokeEdge: (request) async {
          final input = request['input'] as Payload;
          expect(input['task'], 'explore');
          expect(
            (request['tools'] as List).map((t) => t['name']),
            contains('get_shop_details'),
          );
          expect(
            (request['tools'] as List).map((t) => t['name']),
            isNot(contains('update_shop')),
          );
          final results = request['toolResults'] as List? ?? [];
          expect(results, hasLength(round));
          if (round++ < 2) {
            return {
              'toolCalls': [
                call('get_shop_details', {'shopId': 'tomoca'}),
              ],
            };
          }
          expect(results.first['result']['name'], 'Tomoca Coffee');
          return {
            'answer': 'Try Tomoca',
            'shopIds': ['tomoca'],
          };
        },
      );
      final turn = await Directory(d.prefs, api: api).assistant.chat('Coffee?');
      expect(turn.matches.single.id, 'tomoca');
      expect(round, 3);
    },
  );
  test('ask_shop drafts a prefilled message and never sends anything', () async {
    calls = [
      call('ask_shop', {
        'shopId': 'bolesook',
        'message': '  Hello, do you have baby formula in stock?  ',
      }),
    ];
    final turn = await d.assistant.chat(
      'Ask Bole Sook if they have baby formula',
    );
    final ask = turn.ask!;
    expect(ask.shop.id, 'bolesook');
    expect(ask.message, 'Hello, do you have baby formula in stock?');
    expect(results.single['result']['channels'], ['telegram', 'phone']);
    final telegram = telegramMessageUri(ask.shop, ask.message)!;
    expect(telegram.host, 't.me');
    expect(telegram.path, '/boledirectory');
    expect(telegram.queryParameters['text'], ask.message);

    final saved = turn.toStorageJson();
    final restored = ChatTurn.fromStorage(saved, d)!;
    expect(restored.ask!.shop.id, 'bolesook');
    expect(restored.ask!.message, ask.message);
    final gone = ChatTurn.fromStorage({
      ...saved,
      'ask': {'shop': 'gone', 'message': 'Hi'},
    }, d)!;
    expect(gone.ask, isNull);
  });

  test('ask_shop links and guardrails reject missing contacts and owner', () async {
    final wa = Spot(
      'wa',
      'Wa Shop',
      'Coffee',
      'Bole',
      '',
      0,
      whatsapp: '+251 911 000 101',
    );
    final uri = whatsAppMessageUri(wa, 'Hi there')!;
    expect(uri.host, 'wa.me');
    expect(uri.path, '/251911000101');
    expect(uri.queryParameters['text'], 'Hi there');
    expect(telegramMessageUri(wa, 'Hi'), isNull);
    expect(
      whatsAppMessageUri(Spot('p', 'P', 'Coffee', 'Bole', '', 0), 'Hi'),
      isNull,
    );

    calls = [
      call('ask_shop', {'shopId': 'entoto', 'message': 'Are you open?'}),
    ];
    var turn = await d.assistant.chat('Ask Entoto Park');
    expect(turn.ask, isNull);
    expect(results.single['result']['error'], contains('no Telegram'));

    calls = [
      call('ask_shop', {'shopId': 'bolesook', 'message': '   '}),
    ];
    turn = await d.assistant.chat('Ask Bole Sook');
    expect(turn.ask, isNull);
    expect(results.single['result']['error'], isNotNull);

    calls = [
      call('ask_shop', {'shopId': 'bolesook', 'message': 'Hi'}),
    ];
    turn = await d.assistant.chat('Ask', shop: d.shops.first);
    expect(turn.ask, isNull);
    expect(results.single['result']['error'], isNotNull);

    calls = [
      call('ask_shop', {'shopId': d.shops.first.id, 'message': 'Hi'}),
    ];
    turn = await d.assistant.chat('Ask', shop: d.shops.first, owner: true);
    expect(turn.ask, isNull);
    expect(results.single['result']['error'], isNotNull);
  });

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
    );
    await expectLater(
      directory.assistant.chat('repeat'),
      throwsA(isA<AiError>()),
    );
    expect(count, 4);
  });
}
