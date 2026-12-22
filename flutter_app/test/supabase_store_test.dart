import 'package:ethio_spots/directory.dart';
import 'package:ethio_spots/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'photo references accept HTTPS only and never send encoded gallery data',
    () {
      expect(SupabaseStore.photoUrl(''), isNull);
      expect(
        SupabaseStore.photoUrl('https://images.example.org/abc.jpeg'),
        'https://images.example.org/abc.jpeg',
      );
      for (final invalid in [
        'data:image/png;base64,AA==',
        'AA==',
        'file:///tmp/image.png',
        'http://images.example/a',
        'https://user:pass@example.org/a',
      ]) {
        expect(() => SupabaseStore.photoUrl(invalid), throwsFormatException);
      }
    },
  );

  test('cloud rows exclude owner claims and local example ratings', () {
    final sample = Spot(
      'abc',
      'Cafe',
      'Coffee',
      'Arada',
      'Cafe',
      0,
      owned: true,
      ownerName: 'Personal name',
      stars: 4.9,
      menu: const [ListingItem('Latte', 90)],
      latitude: 9.1,
      longitude: 38.7,
    );
    final row = SupabaseStore.listingRow(sample);
    for (final field in [
      'owned',
      'owner_id',
      'ownerName',
      'stars',
      'photo',
      'image',
    ]) {
      expect(row.containsKey(field), isFalse);
    }
    final saved = {...row, 'id': 'abc', 'owner_id': 'owner'};
    expect(SupabaseStore.listing(saved, 'other').owned, isFalse);
    final mine = SupabaseStore.listing(saved, 'owner');
    expect(mine.owned, isTrue);
    expect(mine.menu.single.name, 'Latte');
    expect(mine.latitude, 9.1);
    expect(mine.listingType, 'place');
  });

  testWidgets('Cancelled OAuth returns to a usable sign-in form', (t) async {
    SharedPreferences.setMockInitialValues({});
    final d = await signedOutDirectory(t);
    await t.pumpWidget(EthioSpots(d, signInFailed: true));
    await t.pumpAndSettle();
    expect(find.textContaining('Sign-in was cancelled'), findsOneWidget);
    expect(find.byType(Shell), findsNothing);
    await t.tap(find.text('Sign In'));
    await t.pumpAndSettle();
    expect(find.textContaining('Sign-in was cancelled'), findsNothing);
    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(d.onboarded, isFalse);
  });

  testWidgets(
    'cloud startup ignores old local roles and sign-in cannot bypass authentication',
    (t) async {
      SharedPreferences.setMockInitialValues({
        'directory.v1': '{"onboarded":true,"role":"owner"}',
      });
      final d = await signedOutDirectory(t);
      expect(d.onboarded, isFalse);
      expect(d.shops, isEmpty);
      await t.pumpWidget(EthioSpots(d));
      await t.pumpAndSettle();
      await t.tap(find.text('Get Started'));
      await t.pumpAndSettle();
      await t.tap(find.text('Sign In'));
      await t.pumpAndSettle();
      expect(find.text('Enter your email address.'), findsOneWidget);
      await t.tap(find.text('Sign Up'));
      await t.pumpAndSettle();
      expect(
        find.widgetWithText(FilledButton, 'Create account'),
        findsOneWidget,
      );
      expect(find.byType(Shell), findsNothing);
      expect(find.text('Select Your Role'), findsNothing);
      expect(d.onboarded, isFalse);
    },
  );
}

Future<Directory> signedOutDirectory(WidgetTester t) async {
  final client = (await t.runAsync(
    () async => SupabaseClient(
      'https://example.invalid',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    ),
  ))!;
  addTearDown(client.dispose);
  return Directory(
    await SharedPreferences.getInstance(),
    store: SupabaseStore(client),
  );
}
