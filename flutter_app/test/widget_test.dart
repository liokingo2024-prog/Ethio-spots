import 'dart:ui' show PointerDeviceKind;
import 'package:ethio_spots/main.dart';
import 'package:ethio_spots/ai_api.dart';
import 'package:ethio_spots/embeddings.dart';
import 'package:ethio_spots/directory.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';

late Embeddings model;

Future<Directory> start(
  WidgetTester t, {
  double width = 390,
  AiApi? api,
}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  final d = Directory(
    await SharedPreferences.getInstance(),
    model: model,
    api: api,
  );
  d.onboarded = true;
  await t.pumpWidget(EthioSpots(d));
  await t.pumpAndSettle();
  return d;
}

Future<void> press(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    model = await Embeddings.load();
    for (final name in ['Fraunces', 'Manrope', 'Ethiopic', 'MaterialIcons']) {
      final loader = FontLoader(name)
        ..addFont(
          rootBundle.load(
            'fonts/$name${name == "MaterialIcons" ? "-Regular.otf" : ".ttf"}',
          ),
        );
      await loader.load();
    }
  });
  testWidgets('Explore, search and save across restarts', (t) async {
    final d = await start(t);
    expect(find.text('Entoto Park'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Tomoca');
    await t.pumpAndSettle();
    expect(find.text('Entoto Park'), findsNothing);
    await press(t, find.byTooltip('Save Tomoca Coffee'));
    await press(t, find.widgetWithText(NavigationDestination, 'Saved'));
    expect(find.text('Tomoca Coffee'), findsOneWidget);
    expect(Directory(d.prefs).saved, contains('tomoca'));
    await press(t, find.byTooltip('Unsave Tomoca Coffee'));
    expect(find.text('No spots saved yet'), findsOneWidget);
  });
  testWidgets('Profile page from the drawer has no provider settings', (
    t,
  ) async {
    await start(t);
    expect(find.widgetWithText(NavigationDestination, 'Profile'), findsNothing);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    await press(t, find.byTooltip('Open menu'));
    expect(find.text('AI settings'), findsNothing);
    await press(t, find.widgetWithText(ListTile, 'Profile'));
    expect(find.text('Guest explorer'), findsOneWidget);
    expect(find.text('Dark mode'), findsOneWidget);
    expect(find.text('AI settings'), findsNothing);
    expect(find.textContaining('Connect an API'), findsNothing);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Explore Ethiopia'), findsOneWidget);
  });
  testWidgets('Explore chat floats above the tabs and stays usable on scroll', (
    t,
  ) async {
    await start(t, width: 320);
    final button = find.byType(FloatingActionButton);
    final initial = t.getRect(button);
    expect(initial.right, t.getRect(find.byType(SpotGrid)).right);
    expect(
      initial.bottom,
      lessThan(t.getTopLeft(find.byType(NavigationBar)).dy),
    );
    expect(find.text('AI chat'), findsOneWidget);

    await t.drag(find.byType(ListView).first, const Offset(0, -420));
    await t.pumpAndSettle();
    final compact = t.getRect(button);
    expect(compact.bottomRight, initial.bottomRight);
    expect(compact.width, lessThan(initial.width));
    expect(compact.width, greaterThanOrEqualTo(48));
    expect(find.byTooltip('AI chat'), findsOneWidget);
    await t.tap(button);
    await t.pumpAndSettle();
    expect(find.byType(ShopAssistant), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView).first, const Offset(0, 1400));
    await t.pumpAndSettle();
    expect(t.getRect(button), initial);

    await press(t, find.widgetWithText(NavigationDestination, 'Saved'));
    expect(button, findsNothing);
    await press(t, find.widgetWithText(NavigationDestination, 'Explore'));
    expect(button, findsOneWidget);
  });

  testWidgets('Chat follows the listing column when the window resizes', (
    t,
  ) async {
    await start(t, width: 1440);
    final chat = find.byType(FloatingActionButton);
    final grid = find.byType(SpotGrid);
    final bar = find.byType(TopNav);
    final list = find
        .descendant(of: find.byType(Discover), matching: find.byType(ListView))
        .first;
    expect(find.byType(NavigationBar), findsNothing);
    expect(bar, findsOneWidget);
    expect(t.getRect(bar).left, 0);
    expect(t.getRect(bar).top, 0);
    expect(t.getRect(bar).right, 1440);
    expect(t.getRect(bar).height, 64);
    expect(t.getRect(grid).top, greaterThanOrEqualTo(t.getRect(bar).bottom));
    expect(t.getRect(chat).right, t.getRect(grid).right);
    expect(t.getRect(chat).right, lessThan(1440 - 80));
    expect(t.getRect(list).bottom, 844);
    await t.drag(list, const Offset(0, -1800));
    await t.pumpAndSettle();
    expect(t.getRect(chat).right, t.getRect(grid).right);
    expect(t.getRect(grid).bottom, lessThan(t.getRect(chat).top));
    t.view.physicalSize = const Size(390, 844);
    await t.pumpAndSettle();
    final nav = find.byType(NavigationBar);
    expect(nav, findsOneWidget);
    expect(bar, findsNothing);
    expect(t.widget<NavigationBar>(nav).backgroundColor, Colors.transparent);
    expect(t.getRect(chat).right, t.getRect(grid).right);
    expect(t.getRect(chat).bottom, lessThan(t.getRect(nav).top));
  });

  testWidgets('Wide screens use a top navbar instead of the bottom bar', (
    t,
  ) async {
    final d = await start(t, width: 1440);
    final bar = find.byType(TopNav);
    expect(bar, findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byTooltip('Open menu'), findsNothing);
    expect(find.byTooltip('Change language'), findsOneWidget);
    expect(find.byTooltip('Dark mode'), findsOneWidget);

    await press(
      t,
      find.descendant(of: bar, matching: find.text('My listings')),
    );
    expect(find.text('Habesha Excellence'), findsOneWidget);
    expect(find.text('Add listing'), findsOneWidget);

    await press(t, find.descendant(of: bar, matching: find.text('Profile')));
    expect(find.text('Guest explorer'), findsOneWidget);
    expect(find.text('Your profile is stored on this device.'), findsOneWidget);

    await press(t, find.descendant(of: bar, matching: find.text('Explore')));
    expect(find.text('Entoto Park'), findsOneWidget);
    expect(find.text('Explore Ethiopia'), findsOneWidget);

    await press(t, find.byTooltip('Dark mode'));
    expect(Directory(d.prefs).dark, isTrue);
    await press(t, find.byTooltip('Change language'));
    await press(t, find.text('አማርኛ').last);
    expect(find.text('ያስሱ'), findsOneWidget);
  });

  testWidgets('No API calls from typing or opening Explore chat', (t) async {
    await start(t, width: 320, api: fakeApi((_) => fail('unexpected request')));
    await t.enterText(find.byType(TextField), 'An outdoor walk');
    await t.pumpAndSettle();
    expect(find.text('Entoto Park'), findsOneWidget);
    await press(t, find.text('AI chat'));
    expect(find.text('Set up AI'), findsNothing);
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      'An outdoor walk',
    );
    expect(find.byTooltip('AI settings'), findsNothing);
    expect(find.text('Test API key'), findsNothing);
  });
  testWidgets('Explore chat links results and maintains follow-up context', (
    t,
  ) async {
    final requests = <Payload>[];
    await start(
      t,
      width: 320,
      api: fakeApi((body) {
        requests.add(body);
        return requests.length == 1
            ? {
                'answer': 'Try the shaded trails.',
                'shopIds': ['entoto'],
              }
            : {'answer': 'Telebirr and cash are listed.'};
      }),
    );
    await t.enterText(find.byType(TextField), 'An outdoor walk');
    await t.pumpAndSettle();
    await press(t, find.text('AI chat'));
    expect(requests, isEmpty);
    await press(t, find.byTooltip('Send'));
    expect(find.text('Try the shaded trails.'), findsOneWidget);
    await press(t, find.text('Entoto Park'));
    expect(find.text('About this spot'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'What payments do they take?');
    await press(t, find.byTooltip('Send'));
    expect(find.text('Telebirr and cash are listed.'), findsOneWidget);
    expect(requests.last['history'].single['question'], 'An outdoor walk');
    await press(t, find.byTooltip('New chat'));
    expect(find.text('Try the shaded trails.'), findsNothing);
  });
  testWidgets(
    'Failed chat restores the question for retry without fake replies',
    (t) async {
      var calls = 0;
      await start(
        t,
        api: fakeApi((payload) {
          expect(payload['history'], isEmpty);
          expect(payload['question'], 'Where can I get a latte?');
          calls++;
          return calls == 1
              ? {'answer': null}
              : {'answer': 'Try Tomoca Coffee.'};
        }),
      );
      await press(t, find.text('AI chat'));
      await t.enterText(find.byType(TextField), 'Where can I get a latte?');
      await press(t, find.byTooltip('Send'));
      expect(find.text(AiError.invalid.message), findsOneWidget);
      expect(
        t.widget<TextField>(find.byType(TextField)).controller!.text,
        'Where can I get a latte?',
      );
      await press(t, find.byTooltip('Send'));
      expect(find.text('Try Tomoca Coffee.'), findsOneWidget);
      expect(find.text(AiError.invalid.message), findsNothing);
    },
  );
  testWidgets('Manual add listing moves step by step with progress', (
    t,
  ) async {
    await start(t);
    Finder field(String key) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(TextFormField),
    );
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.text('Add listing'));
    expect(find.textContaining('Step 1 of 6'), findsOneWidget);
    expect(find.text('Basics'), findsOneWidget);
    expect(find.textContaining('17% complete'), findsOneWidget);
    await t.enterText(field('Shop name'), 'Mimi Coffee');
    await press(t, find.text('Next'));
    expect(find.textContaining('Step 2 of 6'), findsOneWidget);
    expect(find.text('Category'), findsWidgets);
    await press(t, find.text('Next'));
    expect(find.textContaining('Step 3 of 6'), findsOneWidget);
    await t.enterText(field('Description'), 'Espresso');
    await press(t, find.text('Next'));
    expect(find.textContaining('Step 4 of 6'), findsOneWidget);
    expect(find.text('Address or landmark'), findsOneWidget);
    await press(t, find.text('Back'));
    expect(find.textContaining('Step 3 of 6'), findsOneWidget);
    expect(
      t.widget<TextFormField>(field('Description')).controller!.text,
      'Espresso',
    );
    await press(t, find.text('Back'));
    expect(find.textContaining('Step 2 of 6'), findsOneWidget);
  });
  testWidgets('Category step searches and keeps a picked category', (t) async {
    final d = await start(t);
    Finder field(String key) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(TextFormField),
    );
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.text('Add listing'));
    await t.enterText(field('Shop name'), 'Buna Bakery');
    await press(t, find.text('Next'));
    expect(find.byKey(const ValueKey('category:Bakery')), findsOneWidget);
    await t.enterText(
      find.byKey(const ValueKey('categorySearch')),
      'bake',
    );
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('category:Bakery')), findsOneWidget);
    expect(find.byKey(const ValueKey('category:Coffee')), findsNothing);
    await press(t, find.byKey(const ValueKey('category:Bakery')));
    expect(
      t
          .widget<ChoiceChip>(find.byKey(const ValueKey('category:Bakery')))
          .selected,
      isTrue,
    );
    await press(t, find.text('Next'));
    await t.enterText(field('Description'), 'Fresh bread');
    await press(t, find.text('Next'));
    await t.enterText(field('Address or landmark'), 'Bole');
    await press(t, find.text('Next'));
    await press(t, find.text('Next'));
    await t.enterText(field('Phone'), '912345678');
    await press(t, find.text('Save listing'));
    expect(Directory(d.prefs).spots.last.category, 'Bakery');
  });
  testWidgets('Service category searches and keeps a picked trade', (t) async {
    final d = await start(t);
    Finder field(String key) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(TextFormField),
    );
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.text('Add listing'));
    await press(t, find.text('Service Provider'));
    await t.enterText(field('Shop name'), 'Sena Solar');
    await press(t, find.text('Next'));
    expect(
      find.byKey(const ValueKey('category:Solar installation')),
      findsOneWidget,
    );
    await t.enterText(find.byKey(const ValueKey('categorySearch')), 'solar');
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('category:Solar installation')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('category:Plumbing')), findsNothing);
    await press(t, find.byKey(const ValueKey('category:Solar installation')));
    expect(
      t
          .widget<ChoiceChip>(
            find.byKey(const ValueKey('category:Solar installation')),
          )
          .selected,
      isTrue,
    );
    await press(t, find.text('Next'));
    await t.enterText(field('Description'), 'Solar panels');
    await press(t, find.text('Next'));
    await press(t, find.text('Comes to you'));
    await t.enterText(field('serviceAreas'), 'Bole');
    await press(t, find.text('Next'));
    await t.enterText(field('Phone'), '912345678');
    await press(t, find.text('Save listing'));
    final saved = Directory(d.prefs).spots.last;
    expect(saved.isService, isTrue);
    expect(saved.category, 'Solar installation');
  });
  testWidgets('Talk button on a listing starts a chat in Talks', (t) async {
    final d = await start(t);
    await press(t, find.text('Entoto Park'));
    expect(find.text('Ask about this spot'), findsNothing);
    await press(t, find.text('Talk'));
    expect(find.byType(TalkPage), findsOneWidget);
    expect(find.text('No messages yet'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Hello, when do you close?');
    await press(t, find.byTooltip('Send message'));
    expect(find.text('Hello, when do you close?'), findsOneWidget);
    expect(find.text('No messages yet'), findsNothing);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    await press(t, find.widgetWithText(NavigationDestination, 'Talks'));
    expect(find.text('Entoto Park'), findsOneWidget);
    expect(find.textContaining('Hello, when do you close?'), findsOneWidget);
    expect(Directory(d.prefs).talks, hasLength(1));
  });
  testWidgets('Shop detail shows only the contacts that were saved', (
    t,
  ) async {
    await start(t);
    await press(t, find.text('Entoto Park'));
    expect(find.text('Connect'), findsNothing);
    expect(find.text('Telegram'), findsNothing);
    expect(find.text('WhatsApp'), findsNothing);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Haji');
    await t.pumpAndSettle();
    await press(t, find.textContaining('Haji Cafe'));
    expect(find.text('Connect'), findsOneWidget);
    expect(find.text('Telegram'), findsNWidgets(2));
    expect(find.text('WhatsApp'), findsNothing);
    expect(find.textContaining('Call +251'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Tomoca');
    await t.pumpAndSettle();
    await press(t, find.text('Tomoca Coffee'));
    expect(find.text('Connect'), findsNothing);
    expect(find.text('Telegram'), findsNothing);
    expect(find.text('WhatsApp'), findsNothing);
  });
  testWidgets('Owner can switch assistant context, including hidden listings', (
    t,
  ) async {
    await start(
      t,
      api: fakeApi((payload) {
        expect(payload['task'], 'owner');
        final shop = payload['shops'].single;
        return {
          'answer': shop['visible']
              ? '2 unanswered reviews'
              : 'turn on visibility',
        };
      }),
    );
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.text('Shop assistant'));
    await press(t, find.text('Improve my listing'));
    expect(find.textContaining('2 unanswered reviews'), findsOneWidget);
    await press(t, find.byType(DropdownButtonFormField<Spot>));
    await press(t, find.text('Unity Park Souvenirs').last);
    await press(t, find.text('Improve my listing'));
    expect(find.textContaining('turn on visibility'), findsOneWidget);
    expect(find.textContaining('2 unanswered reviews'), findsNothing);
  });
  testWidgets('First launch opens Explore directly without sign-in or role choice', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final d = Directory(await SharedPreferences.getInstance(), model: model);
    await t.pumpWidget(EthioSpots(d));
    await t.pumpAndSettle();
    expect(find.byType(Shell), findsOneWidget);
    expect(find.text('Explore Ethiopia'), findsOneWidget);
    expect(find.text('Get Started'), findsNothing);
    expect(find.text('Select Your Role'), findsNothing);
    await press(t, find.text('Entoto Park'));
    expect(find.byType(Details), findsOneWidget);
    expect(find.text('Entoto Park'), findsWidgets);
  });

  testWidgets('Post a review, then reply as a shop owner', (t) async {
    final d = await start(t);
    d.profile = 'Sample reviewer';
    await press(t, find.widgetWithText(ChoiceChip, 'Dining'));
    await press(t, find.text('Habesha Excellence'));
    await press(t, find.text('Reviews'));
    expect(find.text('Your name (optional)'), findsNothing);
    expect(
      find.text('Posting publicly as: Ethio-spots member'),
      findsOneWidget,
    );
    await t.ensureVisible(find.byType(TextField).last);
    await t.enterText(find.byType(TextField).last, 'Fantastic lunch');
    await t.pumpAndSettle();
    await press(t, find.byKey(const ValueKey('reviewUseProfileName')));
    expect(find.text('Posting publicly as: Sample reviewer'), findsOneWidget);
    await press(t, find.text('Post review'));
    expect(find.text('Review posted successfully! Thank you.'), findsOneWidget);
    expect(find.text('Fantastic lunch'), findsOneWidget);
    expect(d.reviews.first.author, 'Sample reviewer');
    expect(d.reviews.first.rating, 5);
    expect(
      find.text('Posting publicly as: Ethio-spots member'),
      findsOneWidget,
    );
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.text('Reviews'));
    await press(t, find.text('Reply'));
    await t.enterText(find.byType(TextField).last, 'Thanks');
    await press(t, find.text('Save'));
    expect(Directory(d.prefs).reviews.first.reply, 'Thanks');
  });
  for (final profile in [
    '',
    'synthetic-email-handle',
    'Synthetic OAuth Name',
  ]) {
    testWidgets('Post review with neutral byline for profile "$profile"', (
      t,
    ) async {
      final d = await start(t, width: 320);
      d.profile = profile;
      await press(t, find.widgetWithText(ChoiceChip, 'Dining'));
      await press(t, find.text('Habesha Excellence'));
      await press(t, find.text('Reviews'));
      final optIn = find.byKey(const ValueKey('reviewUseProfileName'));
      expect(optIn, profile.isEmpty ? findsNothing : findsOneWidget);
      if (profile.isNotEmpty) {
        expect(t.widget<CheckboxListTile>(optIn).value, isFalse);
      }
      expect(
        find.text('Posting publicly as: Ethio-spots member'),
        findsOneWidget,
      );
      await t.ensureVisible(find.byType(TextField).last);
      await t.enterText(find.byType(TextField).last, 'Synthetic review');
      await t.pumpAndSettle();
      await press(t, find.text('Post review'));
      expect(d.reviews.first.author, 'Ethio-spots member');
      expect(Directory(d.prefs).reviews.first.author, 'Ethio-spots member');
      expect(find.text('Ethio-spots member'), findsOneWidget);
    });
  }

  testWidgets(
    'Shop form validates phone, saves a schedule and publishes locally',
    (t) async {
      final d = await start(t);
      Finder field(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextFormField),
      );
      await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
      await press(t, find.text('Add listing'));
      await t.enterText(field('Shop name'), 'Mimi Coffee');
      await press(t, find.text('Next'));
      await press(t, find.text('Next'));
      await t.enterText(field('Description'), 'Espresso');
      await press(t, find.text('Next'));
      await t.enterText(field('Address or landmark'), 'Bole');
      await press(t, find.text('Next'));
      await press(t, find.text('Business hours'));
      await press(t, find.text('Monday'));
      await press(t, find.text('Save'));
      await press(t, find.text('Next'));
      await t.enterText(field('Phone'), '123');
      await press(t, find.text('Save listing'));
      expect(find.text('Use 9 digits starting with 7 or 9'), findsOneWidget);
      await t.enterText(field('Phone'), '912345678');
      await press(t, find.text('Save listing'));
      final shop = Directory(d.prefs).spots.last;
      expect(shop.name, 'Mimi Coffee');
      expect(shop.hours.first, 'Closed');
      await press(t, find.text('Explore'));
      expect(find.text(shop.name), findsOneWidget);
    },
  );
  testWidgets('Shop location picker updates coordinates in the editor', (
    t,
  ) async {
    await start(t);
    Finder field(String key) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(TextFormField),
    );
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.text('Add listing'));
    await t.enterText(field('Shop name'), 'Pin Shop');
    await press(t, find.text('Next'));
    await press(t, find.text('Next'));
    await t.enterText(field('Description'), 'Pin test');
    await press(t, find.text('Next'));
    expect(find.text('Choose a shop pin'), findsOneWidget);
    await press(t, find.text('Shop location'));
    final map = find.byType(MapView);
    expect(map, findsOneWidget);
    await t.tapAt(t.getRect(map).center + const Offset(-60, -40));
    await t.pumpAndSettle();
    final shown = t.widget<Text>(find.textContaining('° N').last).data!;
    expect(shown, isNot(MapPoint.cityCenter.label));
    await press(t, find.text('Save pin'));
    expect(find.text('Choose a shop pin'), findsNothing);
    expect(find.text(shown), findsOneWidget);
  });
  testWidgets('Shop detail location tab shows the map and pin coordinates', (
    t,
  ) async {
    await start(t);
    await press(t, find.text('Entoto Park'));
    await press(t, find.text('Location'));
    expect(find.byType(MapView), findsOneWidget);
    expect(find.text('9.0815° N, 38.7645° E'), findsOneWidget);
    await press(t, find.byTooltip('Full screen'));
    expect(t.getSize(find.byType(MapView)).height, greaterThan(700));
    await press(t, find.text('Show route'));
    expect(find.text('Starting point'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byTooltip('Full screen'), findsOneWidget);
    expect(find.text('Location & Directions'), findsOneWidget);
  });
  testWidgets('Narrow layout and dark mode', (t) async {
    final d = await start(t, width: 320);
    final background = find.byType(AppBackground);
    expect(background, findsOneWidget);
    expect(t.widget<AppBackground>(background).dark, isFalse);
    await press(t, find.byTooltip('Open menu'));
    await press(t, find.widgetWithText(ListTile, 'Profile'));
    expect(find.text('Guest explorer'), findsOneWidget);
    await press(t, find.text('Dark mode'));
    expect(Directory(d.prefs).dark, isTrue);
    expect(
      t
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Dark mode'),
          )
          .value,
      isTrue,
    );
    expect(t.widget<AppBackground>(background).dark, isTrue);
  });

  testWidgets('My listings visibility controls discovery and saved spots', (
    t,
  ) async {
    final d = await start(t, width: 1024);
    await press(t, find.byTooltip('Save Habesha Excellence'));
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.text('Visible in Explore').first);
    await press(t, find.widgetWithText(NavigationDestination, 'Saved'));
    expect(find.text('No spots saved yet'), findsOneWidget);
    expect(Directory(d.prefs).shops.first.live, isFalse);
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.text('Hidden'));
    await press(t, find.widgetWithText(NavigationDestination, 'Saved'));
    expect(find.text('Habesha Excellence'), findsOneWidget);
  });
  testWidgets('Amharic and Oromo navigation persist', (t) async {
    final d = await start(t, width: 360);
    await press(t, find.byTooltip('Open menu'));
    await press(t, find.text('English'));
    await press(t, find.text('አማርኛ').last);
    expect(find.text('ያስሱ'), findsNWidgets(2));
    await press(t, find.text('አማርኛ'));
    await press(t, find.text('Afaan Oromoo').last);
    expect(find.text('Kuufame'), findsNWidgets(2));
    expect(Directory(d.prefs).language, 2);
  });
  testWidgets('Shop search and visibility filters combine and reset', (
    t,
  ) async {
    await start(t);
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await t.enterText(find.byType(TextField), 'bOLe');
    await t.pumpAndSettle();
    expect(find.text('Habesha Excellence'), findsOneWidget);
    expect(find.text('Unity Park Souvenirs'), findsNothing);
    await press(t, find.byTooltip('Filter listings'));
    Finder filterItem(String name) => find.ancestor(
      of: find.text(name),
      matching: find.byWidgetPredicate(
        (widget) => widget is CheckedPopupMenuItem,
      ),
    );
    await press(t, filterItem('Hidden'));
    expect(find.text('No matching listings'), findsOneWidget);
    await press(t, find.byTooltip('Clear search'));
    expect(find.text('Unity Park Souvenirs'), findsOneWidget);
    expect(find.text('Habesha Excellence'), findsNothing);
    await press(t, find.byTooltip('Filter listings'));
    await press(t, filterItem('Missing map pin'));
    expect(find.text('Habesha Excellence'), findsNothing);
    expect(find.text('Unity Park Souvenirs'), findsOneWidget);
  });

  testWidgets('Review inbox and activity stay scoped to owned shops', (
    t,
  ) async {
    final d = await start(t);
    d.views.addAll({'habesha': 27, 'tomoca': 60});
    d.addReview('habesha', 2, 'Try different hours', 'Someone');
    d.addReview('tomoca', 1, 'Unrelated review', 'Guest');
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.text('Activity'));
    expect(find.text('27'), findsOneWidget);
    expect(find.text('87'), findsNothing);
    await press(t, find.text('Habesha Excellence'));
    expect(find.byType(ReviewCard), findsNWidgets(3));
    await press(t, find.byType(DropdownButtonFormField<String>));
    await press(t, find.text('All listings').last);
    expect(find.byType(ReviewCard), findsNWidgets(d.inbox.length));
    await press(t, find.text('1–3 stars'));
    expect(find.text('Try different hours'), findsOneWidget);
    expect(find.text('Unrelated review'), findsNothing);
    await press(t, find.text('With photos'));
    expect(find.text('No matching reviews.'), findsOneWidget);
  });

  testWidgets(
    'The shop menu opens the assistant and pin picker for that shop',
    (t) async {
      final d = await start(t);
      await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
      await press(t, find.byTooltip('Manage Unity Park Souvenirs'));
      await press(t, find.text('Shop assistant').last);
      expect(
        t
            .widget<DropdownButtonFormField<Spot>>(
              find.byType(DropdownButtonFormField<Spot>),
            )
            .initialValue
            ?.id,
        'souvenirs',
      );
      await t.pageBack();
      await t.pumpAndSettle();
      await press(t, find.byTooltip('Manage Unity Park Souvenirs'));
      await press(t, find.text('Add map pin'));
      await t.tapAt(
        t.getRect(find.byType(MapView)).center + const Offset(50, 50),
      );
      await t.pumpAndSettle();
      await press(t, find.text('Save pin'));
      final shop = Directory(
        d.prefs,
      ).shops.firstWhere((s) => s.id == 'souvenirs');
      expect(shop.hasPin, isTrue);
      expect(shop.live, isFalse);
    },
  );

  testWidgets('Shop menu confirms deletion and removes related local data', (
    t,
  ) async {
    final d = await start(t);
    d.views['habesha'] = 9;
    d.saved.add('habesha');
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.byTooltip('Manage Habesha Excellence'));
    await press(t, find.text('Delete listing'));
    await press(t, find.text('Cancel'));
    expect(find.text('Habesha Excellence'), findsOneWidget);
    await press(t, find.byTooltip('Manage Habesha Excellence'));
    await press(t, find.text('Delete listing'));
    await press(t, find.text('Delete'));
    final restored = Directory(d.prefs);
    expect(restored.spots.any((s) => s.id == 'habesha'), isFalse);
    expect(restored.saved.contains('habesha'), isFalse);
    expect(restored.views.containsKey('habesha'), isFalse);
    expect(restored.reviews.any((r) => r.spot == 'habesha'), isFalse);
    expect(find.text('Unity Park Souvenirs'), findsOneWidget);
  });

  testWidgets('My listings works on narrow screens in all three languages', (
    t,
  ) async {
    final d = await start(t, width: 320);
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    for (final (language, title, reviews) in [
      (0, 'My listings', 'Reviews'),
      (1, 'መዝገቦቼ', 'አስተያየቶች'),
      (2, 'Galmeewwan koo', 'Yaadawwan'),
    ]) {
      d.language = language;
      d.dark = language == 2;
      await d.persist();
      await t.pumpAndSettle();
      expect(find.text(title), findsNWidgets(2));
      await press(t, find.text(reviews));
      expect(find.byType(ReviewCard), findsNWidgets(d.inbox.length));
      await t.pageBack();
      await t.pumpAndSettle();
      await press(
        t,
        find.text(['Add listing', 'መዝገብ ጨምር', 'Galmee dabali'][language]),
      );
      expect(
        find.text(['Basics', 'መሠረታዊ', 'Bu’uura'][language]),
        findsOneWidget,
      );
      await t.pageBack();
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
  });
  testWidgets(
    'Drawer uses the same destinations and active tab as the bottom bar',
    (t) async {
      await start(t);
      expect(find.text('Explore Ethiopia'), findsOneWidget);
      expect(find.text('Addis Ababa'), findsNothing);
      await press(t, find.byTooltip('Open menu'));
      for (final name in ['Explore', 'Talks', 'Saved', 'My listings', 'Profile']) {
        expect(find.widgetWithText(ListTile, name), findsOneWidget);
      }
      expect(
        t.widget<ListTile>(find.widgetWithText(ListTile, 'Explore')).selected,
        isTrue,
      );
      await press(t, find.widgetWithText(ListTile, 'Saved'));
      expect(
        t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      expect(find.text('No spots saved yet'), findsOneWidget);
      await press(t, find.byTooltip('Open menu'));
      expect(
        t.widget<ListTile>(find.widgetWithText(ListTile, 'Saved')).selected,
        isTrue,
      );
      await press(t, find.widgetWithText(ListTile, 'Profile'));
      expect(find.text('Guest explorer'), findsOneWidget);
      expect(
        find.text('Your profile is stored on this device.'),
        findsOneWidget,
      );
      await t.pageBack();
      await t.pumpAndSettle();
      expect(
        t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
    },
  );

  testWidgets('Drawer language and theme work on a narrow screen', (t) async {
    final d = await start(t, width: 320);
    await press(t, find.byTooltip('Open menu'));
    await press(t, find.text('Dark mode'));
    expect(d.dark, isTrue);
    await press(t, find.text('Language'));
    await press(t, find.text('አማርኛ').last);
    expect(Directory(d.prefs).language, 1);
    await press(t, find.byTooltip('ምናሌውን ዝጋ'));
    expect(find.text('ኢትዮጵያን ያስሱ'), findsOneWidget);
    await press(t, find.byTooltip('ምናሌውን ክፈት'));
    await press(t, find.text('ቋንቋ'));
    await press(t, find.text('Afaan Oromoo').last);
    expect(find.text('Qindaa’ina AI'), findsNothing);
    await press(t, find.byTooltip('Baafata cufi'));
    expect(find.text('Itoophiyaa sakatta’i'), findsOneWidget);
    await press(t, find.byTooltip('Baafata bani'));
    await press(t, find.widgetWithText(ListTile, 'Eenyummaa'));
    expect(find.text('Afaan Oromoo'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Explore and offline chat find services with the model loaded', (
    t,
  ) async {
    final d = await start(t, width: 360);
    expect(d.ai.search('plumber near me').single.id, 'bole-plumber');
    expect(d.ai.search('phone repair in Sebeta').single.id, 'sebeta-screen');
    await press(t, find.text('Services'));
    expect(find.text('Entoto Park'), findsNothing);
    expect(find.text('From 200 Birr'), findsOneWidget);
    expect(find.text('1,500–3,000 Birr'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'phone repair in Sebeta');
    await t.pumpAndSettle();
    expect(find.text('Selam Phone Repair'), findsOneWidget);
    expect(find.text('Dawit Mobile Plumbing'), findsNothing);
    await press(t, find.byTooltip('AI chat'));
    await press(t, find.byTooltip('Send'));
    expect(find.text('Selam Phone Repair'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'plumber near me');
    await press(t, find.byTooltip('Send'));
    await press(t, find.text('Dawit Mobile Plumbing'));
    expect(find.text('Service · Comes to you'), findsOneWidget);
    expect(find.text('Emergency / On-call'), findsOneWidget);
    await press(t, find.text('Location'));
    expect(find.byType(MapView), findsNothing);
    expect(find.text('Bole, Gerji, Yeka'), findsWidgets);
  });

  testWidgets(
    'Create and edit mobile provider with range, areas and required contact',
    (t) async {
      final d = await start(t, width: 320);
      await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
      await press(t, find.text('Add listing'));
      Finder field(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextFormField),
      );
      await press(t, find.text('Service Provider'));
      await t.enterText(field('Shop name'), 'Sena Electric');
      await press(t, find.text('Next'));
      expect(find.textContaining('Step 2 of 6'), findsOneWidget);
      await press(t, find.text('Next'));
      await t.enterText(field('Description'), 'Electrical repairs');
      await press(t, find.text('Next'));
      expect(find.textContaining('Step 4 of 6'), findsOneWidget);
      await press(t, find.text('Comes to you'));
      expect(find.textContaining('Step 4 of 5'), findsOneWidget);
      expect(find.text('Business hours'), findsNothing);
      expect(find.text('Shop location'), findsNothing);
      expect(find.text('Add item'), findsNothing);
      await press(t, find.text('Range'));
      await t.enterText(field('serviceAreas'), ' Bole, Sebeta, bole, ');
      await t.enterText(field('priceMin'), '1,500');
      await t.enterText(field('priceMax'), '900');
      await press(t, find.text('Emergency / On-call'));
      await press(t, find.text('Next'));
      expect(find.text('Maximum must be at least the minimum'), findsOneWidget);
      await t.enterText(field('priceMax'), '3000');
      await press(t, find.text('Next'));
      expect(find.textContaining('Step 5 of 5'), findsOneWidget);
      await press(t, find.text('Save listing'));
      expect(find.text('Enter contact phone'), findsOneWidget);
      await t.enterText(field('Phone'), '0911000108');
      await press(t, find.text('Save listing'));
      final saved = Directory(d.prefs).spots.last;
      expect(saved.isService, isTrue);
      expect(saved.contactPhone, '911000108');
      expect(saved.serviceAreas, ['Bole', 'Sebeta']);
      expect(saved.isEmergency, isTrue);
      expect(saved.priceLabel, '1,500–3,000 Birr');
      await press(t, find.text('Edit').first);
      await press(t, find.text('Starting from'));
      await press(t, find.text('Both'));
      await t.enterText(field('Address or landmark'), 'Sebeta');
      await press(t, find.text('Save listing'));
      final updated = Directory(d.prefs).spots.last;
      expect(updated.id, saved.id);
      expect(updated.serviceMode, 'both');
      expect(updated.priceLabel, 'From 1,500 Birr');
      expect(updated.priceMax, isNull);
      expect(updated.serviceAreas, saved.serviceAreas);
      expect(updated.isEmergency, isTrue);
    },
  );

  testWidgets('Fixed menu items survive editing and appear on the place page', (
    t,
  ) async {
    final d = await start(t);
    await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
    await press(t, find.text('Edit').first);
    expect(find.text('Service mode'), findsNothing);
    await press(t, find.text('Add item'));
    await t.enterText(find.byType(TextFormField).at(6), 'Tibs');
    await t.enterText(find.byType(TextFormField).at(7), '355.50');
    await press(t, find.text('Save listing'));
    final item = Directory(d.prefs).shops.first.menu.single;
    expect(item.name, 'Tibs');
    expect(item.price, 355.50);
    await press(t, find.widgetWithText(NavigationDestination, 'Explore'));
    await press(t, find.text('Habesha Excellence'));
    expect(find.text('Tibs'), findsOneWidget);
    expect(find.text('355.50 Birr'), findsOneWidget);
  });

  testWidgets(
    'Service visibility, assistant edits, activity and reviews share one listing',
    (t) async {
      final d = await start(
        t,
        api: fakeApi((payload) {
          expect(payload['task'], 'owner');
          final provider = payload['shops'].single;
          expect(provider['id'], 'bole-plumber');
          expect(provider['visible'], false);
          expect(provider['serviceAreas'], contains('Yeka'));
          expect(provider['viewsOnDevice'], 17);
          if (payload['toolResults'] != null) {
            return {'answer': 'Review the draft.'};
          }
          return {
            'toolCalls': [
              {
                'name': 'update_shop',
                'arguments': {
                  'shopId': 'bole-plumber',
                  'description': 'Plumbing and drain repairs.',
                },
              },
            ],
          };
        }),
      );
      d.views['bole-plumber'] = 17;
      d.addReview('bole-plumber', 5, 'Fixed our sink', 'Dani');
      await press(t, find.widgetWithText(NavigationDestination, 'My listings'));
      await t.enterText(find.byType(TextField), 'Gerji');
      await t.pumpAndSettle();
      await press(t, find.text('Visible in Explore'));
      expect(d.ai.search('plumber near me'), isEmpty);
      await press(t, find.byTooltip('Manage Dawit Mobile Plumbing'));
      expect(find.text('Add map pin'), findsNothing);
      await press(t, find.text('Shop assistant').last);
      await t.enterText(
        find.byType(TextField),
        'Update my description to Plumbing and drain repairs.',
      );
      await press(t, find.byTooltip('Send'));
      await press(t, find.text('Review changes'));
      await press(t, find.text('Save listing'));
      final provider = Directory(
        d.prefs,
      ).shops.singleWhere((s) => s.id == 'bole-plumber');
      expect(provider.about, 'Plumbing and drain repairs.');
      expect(provider.live, false);
      expect(provider.mobileOnly, true);
      expect(provider.serviceAreas, ['Bole', 'Gerji', 'Yeka']);
      expect(provider.priceLabel, 'From 200 Birr');
      expect(provider.isEmergency, true);
      await t.pageBack();
      await t.pumpAndSettle();
      await press(t, find.text('Activity'));
      await press(t, find.text('Dawit Mobile Plumbing'));
      expect(find.text('Fixed our sink'), findsOneWidget);
    },
  );
  testWidgets('Spot cards lift on mouse hover', (t) async {
    await start(t, width: 1440);
    final card = find.byType(SpotCard).first;
    final image = find.descendant(
      of: card,
      matching: find.byType(SpotImage),
    );
    final before = t.getRect(image);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(t.getCenter(card));
    await t.pumpAndSettle();
    expect(t.getRect(image).width, greaterThan(before.width));
  });
  testWidgets('Reveal shows its child instantly when animations are disabled', (
    t,
  ) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: Reveal(child: Text('Hello')))),
    );
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
    final fade = find.ancestor(
      of: find.text('Hello'),
      matching: find.byType(Opacity),
    );
    expect(t.widget<Opacity>(fade).opacity, 1);
  });
}
