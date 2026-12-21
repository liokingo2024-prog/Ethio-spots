import 'dart:convert';

import 'package:ethio_spots/directory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';

void main() {
  late Directory d;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    d = Directory(await SharedPreferences.getInstance())..onboarded = true;
  });

  test(
    'old places remain intact and deleted example providers stay deleted',
    () async {
      final place = d.spots.first.toJson()..remove('listingType');
      await d.prefs.setString(
        'directory.v1',
        jsonEncode({
          'spots': [place],
          'saved': [place['id']],
          'reviews': [],
          'views': {place['id']: 5},
        }),
      );
      final upgraded = Directory(d.prefs);
      expect(upgraded.spots.first.listingType, 'place');
      expect(upgraded.spots.first.toJson()..remove('listingType'), place);
      expect(upgraded.spots.where((s) => s.isService), hasLength(4));
      upgraded.deleteShop(upgraded.spots.last);
      await upgraded.persist();
      final reloaded = Directory(d.prefs);
      expect(reloaded.spots.where((s) => s.isService), hasLength(3));
      expect(reloaded.views[place['id']], 5);
      expect(reloaded.saved, contains(place['id']));
    },
  );

  test(
    'keyword search, service coverage and visibility work before embeddings load',
    () async {
      final results = d.ai.search('', category: 'Services');
      expect(results, hasLength(4));
      expect(d.ai.search('service providers'), unorderedEquals(results));
      expect(d.ai.search('services in Bole').single.id, 'bole-plumber');
      expect(results.map((s) => s.serviceMode).toSet(), {
        'mobile',
        'both',
        'on_site',
      });
      expect(
        d.ai.search('phone repair in Sebeta').single.priceLabel,
        '1,500–3,000 Birr',
      );
      expect(d.ai.search('plumber near me').single.priceLabel, 'From 200 Birr');
      expect(d.ai.search('mechanic in Modjo').single.area, 'Adama');
      expect(d.ai.search('laundry in Tabor').single.priceLabel, '120 Birr');
      final plumber = d.ai.search('plumber in Gerji').single;
      expect(plumber.isEmergency, isTrue);
      expect(plumber.phone, plumber.contactPhone);
      expect(plumber.hasPin, isFalse);
      expect(d.ai.search('plumber in Sebeta'), isEmpty);
      plumber.live = false;
      await d.persist();
      final restored = Directory(d.prefs);
      expect(restored.ai.search('plumber near me'), isEmpty);
      expect(restored.shops.where((s) => s.mobileOnly).first.live, isFalse);
      expect(
        (await restored.assistant.chat('plumber near me')).matches,
        isEmpty,
      );
    },
  );

  test(
    'assistant search tools include public service facts without private activity',
    () async {
      final api = fakeApi((payload) {
        final listing = payload['shops'].first;
        expect(listing['listingType'], 'service');
        expect(listing['serviceMode'], 'mobile');
        expect(listing['priceMin'], 200);
        expect(listing['serviceAreas'], contains('Gerji'));
        expect(listing['isEmergency'], isTrue);
        expect(listing['viewsOnDevice'], isNull);
        if (!payload.containsKey('toolResults')) {
          return {
            'toolCalls': [
              {
                'name': 'search_shops',
                'arguments': {'query': 'plumber in Gerji'},
              },
              {
                'name': 'get_directions',
                'arguments': {'shopId': 'bole-plumber'},
              },
            ],
          };
        }
        final results = payload['toolResults'];
        expect(
          results.first['result']['shops'].single['priceType'],
          'starting_from',
        );
        expect(results.last['result']['error'], isNotNull);
        return {
          'answer': 'Call for a visit.',
          'shopIds': ['bole-plumber'],
        };
      });
      final directory = Directory(d.prefs, api: api)..configureAi(firebase);
      final turn = await directory.assistant.chat('plumber near me');
      expect(turn.matches.single.mobileOnly, isTrue);
      expect(turn.directions, isEmpty);
    },
  );
}
