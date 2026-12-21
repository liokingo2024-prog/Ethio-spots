// Run only against a disposable local Supabase stack with email confirmation off.
import 'package:ethio_spots/directory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

void main() {
  const port = int.fromEnvironment('LOCAL_SUPABASE_PORT', defaultValue: 54321);
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  test(
    'two real Supabase sessions isolate profiles, listings, votes and replies',
    () async {
      SharedPreferences.setMockInitialValues({
        'directory.v1': 'local demo data',
      });
      final prefs = await SharedPreferences.getInstance();
      final password = const Uuid().v4();
      Future<Directory> account(String role) async {
        final c = SupabaseClient(
          'http://127.0.0.1:$port',
          key,
          authOptions: AuthClientOptions(
            pkceAsyncStorage: SharedPreferencesGotrueAsyncStorage(),
          ),
        );
        addTearDown(c.dispose);
        final email = 'ethio-${const Uuid().v4()}@example.com';
        await c.auth.signUp(email: email, password: password);
        await c.auth.signOut();
        await c.auth.signInWithPassword(email: email, password: password);
        final store = SupabaseStore(c);
        final d = Directory(prefs, store: store);
        expect(d.spots, isEmpty);
        await store.load(d);
        expect(d.onboarded, isFalse);
        expect(await d.completeProfile(role, name: role), isTrue);
        expect(await d.preferences(night: true, locale: 1), isTrue);
        await store.load(d);
        expect(d.onboarded, isTrue);
        expect(d.dark, isTrue);
        expect(d.language, 1);
        expect(d.role, role);
        return d;
      }

      final owner = await account('owner');
      final guest = await account('customer');
      final a = owner.store!, b = guest.store!;
      expect(await a.client.rpc('ethio_claim_ai_call'), isTrue);
      await expectLater(
        a.client.from('ethio_ai_usage').select(),
        throwsA(isA<PostgrestException>()),
      );
      final cafe = Spot(
        owner.newListingId(),
        'Buna',
        'Coffee',
        'Hawassa',
        'Coffee and cake',
        0,
        owned: true,
        latitude: 7.06,
        longitude: 38.48,
        menu: const [ListingItem('Buna', 35)],
      );
      expect(await owner.saveListing(cafe, null), isTrue);
      await b.load(guest);
      final place = guest.spots.singleWhere((s) => s.id == cafe.id);
      expect(place.menu.single.price, 35);
      expect(place.hasPin, true);
      await a.delete(cafe);
      final id = owner.newListingId();
      final spot = Spot(
        id,
        'Test plumber',
        'Plumbing',
        'Bole',
        'Repairs',
        -1,
        owned: true,
        listingType: 'service',
        serviceMode: 'mobile',
        serviceAreas: ['Bole', 'Gerji'],
        priceType: 'starting_from',
        priceMin: 200,
        isEmergency: true,
        contactPhone: '911000102',
        image: 'https://example.com/plumber.webp',
      );
      expect(await owner.saveListing(spot, null), isTrue);
      await expectLater(
        a.update(id, {'photo_url': 'data:image/png;base64,AA=='}),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        a.update(id, {'phone': ''}),
        throwsA(isA<PostgrestException>()),
      );
      await b.load(guest);
      final other = guest.spots.singleWhere((s) => s.id == id);
      expect(other.owned, isFalse);
      expect(other.priceLabel, 'From 200 Birr');
      expect(other.image, spot.image);
      expect(other.serviceAreas, spot.serviceAreas);
      expect(
        await b.client.from('ethio_profiles').select().eq('id', a.uid),
        isEmpty,
      );
      expect(
        await b.client
            .from('ethio_listings')
            .update({'name': 'wrong'})
            .eq('id', id)
            .select(),
        isEmpty,
      );
      expect(
        await b.client.from('ethio_listings').delete().eq('id', id).select(),
        isEmpty,
      );
      await guest.view(other);
      await b.toggle('ethio_bookmarks', 'listing_id', id, true);
      expect(await guest.addReview(id, 5, 'Excellent', 'Customer'), isTrue);
      final r = guest.forSpot(other).single;
      await expectLater(
        a.client.from('ethio_reviews').select('author_id'),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        b.client.from('ethio_reviews').insert({
          'listing_id': id,
          'author': 'Reader',
          'rating': 5,
          'note': 'Nice',
          'reply': 'Owner',
        }),
        throwsA(isA<PostgrestException>()),
      );
      expect(await guest.reply(r, 'Not an owner'), isFalse);
      await b.toggle('ethio_votes', 'review_id', r.id, true);
      await a.load(owner);
      expect(owner.saved, isNot(contains(id)));
      expect(owner.views[id], 1);
      expect(owner.saves[id], 1);
      final review = owner.forSpot(spot).single;
      expect(review.helpfulCount, 1);
      expect(review.helpful, isFalse);
      expect(await owner.reply(review, 'Thank you'), isTrue);
      await expectLater(
        a.client.from('ethio_reviews').update({'rating': 1}).eq('id', r.id),
        throwsA(isA<PostgrestException>()),
      );
      await b.load(guest);
      expect(guest.forSpot(other).single.reply, 'Thank you');
      expect(guest.forSpot(other).single.helpful, isTrue);
      expect(guest.saved, contains(id));
      await a.update(id, {'live': false});
      await b.load(guest);
      expect(guest.spots.any((s) => s.id == id), isFalse);
      expect(guest.forSpot(other), isEmpty);
      expect(await guest.addReview(id, 1, 'Hidden', 'Reader'), isFalse);
      await a.load(owner);
      expect(owner.forSpot(spot), hasLength(1));
      await a.delete(spot);
      await b.load(guest);
      expect(guest.saved, isNot(contains(id)));
      expect(prefs.getString('directory.v1'), 'local demo data');
      await guest.signOut();
      expect(b.client.auth.currentSession, isNull);
      expect(() => b.uid, throwsStateError);
    },
  );
}
