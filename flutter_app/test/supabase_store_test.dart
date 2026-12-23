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

  test('talk rows group messages by thread', () {
    final talks = SupabaseStore.talkList([
      {
        'id': 'talk-1',
        'listing_id': 'list-1',
        'customer_id': 'cust-1',
        'listing_name': 'Tomoca Coffee',
        'customer_name': 'Almaz',
        'created_at': '2026-12-24T10:00:00Z',
      },
    ], [
      {
        'id': 'm-1',
        'talk_id': 'talk-1',
        'sender_id': 'cust-1',
        'body': 'Hello',
        'created_at': '2026-12-24T10:01:00Z',
      },
      {
        'id': 'm-2',
        'talk_id': 'talk-other',
        'sender_id': 'cust-2',
        'body': 'Other thread',
        'created_at': '2026-12-24T10:02:00Z',
      },
    ]);
    expect(talks, hasLength(1));
    final talk = talks.single;
    expect(talk.listingId, 'list-1');
    expect(talk.customerId, 'cust-1');
    expect(talk.listingName, 'Tomoca Coffee');
    expect(talk.customerName, 'Almaz');
    expect(talk.messages.single.body, 'Hello');
    expect(talk.messages.single.senderId, 'cust-1');
    expect(
      talk.updatedAt,
      DateTime.parse('2026-12-24T10:01:00Z').millisecondsSinceEpoch,
    );
    expect(
      SupabaseStore.talkList(const [], const []),
      isEmpty,
    );
  });

  testWidgets('Cancelled OAuth opens sign-in over the browsable directory', (
  t,
) async {
  SharedPreferences.setMockInitialValues({});
  final d = await signedOutDirectory(t);
  await t.pumpWidget(EthioSpots(d, signInFailed: true));
  await t.pumpAndSettle();
  expect(find.byType(Shell, skipOffstage: false), findsOneWidget);
  expect(find.byType(SignInPage), findsOneWidget);
  expect(find.textContaining('Sign-in was cancelled'), findsOneWidget);
  await t.tap(find.widgetWithText(FilledButton, 'Sign In'));
  await t.pumpAndSettle();
  expect(find.textContaining('Sign-in was cancelled'), findsNothing);
  expect(find.text('Enter your email address.'), findsOneWidget);
});

testWidgets(
  'Guests browse without roles and only gated features ask to sign in',
  (t) async {
    SharedPreferences.setMockInitialValues({
      'directory.v1': '{"onboarded":true,"role":"owner"}',
    });
    final d = await signedOutDirectory(t);
    expect(d.onboarded, isFalse);
    expect(d.shops, isEmpty);
    expect(d.needsSignIn, isTrue);
    await t.pumpWidget(EthioSpots(d));
    await t.pumpAndSettle();
    expect(find.byType(Shell), findsOneWidget);
    expect(find.text('Select Your Role'), findsNothing);
    expect(find.text('Get Started'), findsNothing);

    // AI chat requires sign-in.
    await t.tap(find.byTooltip('AI chat'));
    await t.pumpAndSettle();
    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.text('Sign in to use AI chat.'), findsOneWidget);
    expect(find.text('Select Your Role'), findsNothing);
    await t.pageBack();
    await t.pumpAndSettle();

    // Talks require sign-in.
    await t.tap(find.widgetWithText(NavigationDestination, 'Talks'));
    await t.pumpAndSettle();
    expect(
      find.text('Sign in to talk to shops and services.'),
      findsOneWidget,
    );
    expect(find.text('No talks yet'), findsNothing);

    // Listing management requires sign-in and shows a single Sign in action.
    await t.tap(find.widgetWithText(NavigationDestination, 'My listings'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Sign in to add and manage your listings'),
      findsOneWidget,
    );
    await t.tap(find.text('Sign in'));
    await t.pumpAndSettle();
    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.text('Select Your Role'), findsNothing);

    // Account form still validates credentials and offers sign up.
    await t.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await t.pumpAndSettle();
    expect(find.text('Enter your email address.'), findsOneWidget);
    await t.tap(find.text('Sign Up'));
    await t.pumpAndSettle();
    expect(
      find.widgetWithText(FilledButton, 'Create account'),
      findsOneWidget,
    );
  },
);

testWidgets('Guest sees review form sign-in gate instead of rating form', (
  t,
) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  final d = await signedOutDirectory(t);
  final s = Spot(
    'guest-spot',
    'Guest Cafe',
    'Coffee',
    'Bole',
    'Coffee and cake',
    0,
    live: true,
  );
  d.spots.add(s);
  await t.pumpWidget(MaterialApp(home: Details(d, s)));
  await t.pumpAndSettle();
  await t.ensureVisible(find.text('Reviews').first);
  await t.pumpAndSettle();
  await t.tap(find.text('Reviews').first);
  await t.pumpAndSettle();
  expect(find.text('Sign in to comment and rate'), findsOneWidget);
  expect(find.text('Post review'), findsNothing);
  expect(find.text('Shop Owner'), findsNothing);
});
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
