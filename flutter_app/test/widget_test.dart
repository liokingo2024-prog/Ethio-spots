import 'package:ethio_spots/main.dart';
import 'package:ethio_spots/directory.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Directory> start(WidgetTester t, {double width = 390}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  final d = Directory(await SharedPreferences.getInstance());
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
    expect(find.text('Build your own guide'), findsOneWidget);
  });
  testWidgets('Post a review, then reply as a shop owner', (t) async {
    final d = await start(t);
    await press(t, find.widgetWithText(ChoiceChip, 'Dining'));
    await press(t, find.text('Habesha Excellence'));
    await press(t, find.text('Reviews'));
    await press(t, find.text('Write a review'));
    await press(t, find.byTooltip('5 stars'));
    await t.enterText(find.byType(TextField).last, 'Fantastic lunch');
    await t.pumpAndSettle();
    await press(t, find.text('Post review'));
    expect(find.text('Fantastic lunch'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    await press(t, find.text('Studio'));
    await press(t, find.text('Review inbox'));
    await press(t, find.text('Reply'));
    await t.enterText(find.byType(TextField).last, 'Thanks');
    await press(t, find.text('Save'));
    expect(Directory(d.prefs).reviews.first.reply, 'Thanks');
  });
  testWidgets(
    'Shop form validates phone, saves a schedule and publishes locally',
    (t) async {
      final d = await start(t);
      await press(t, find.text('Studio'));
      await press(t, find.text('Add shop'));
      final fields = find.byType(TextFormField);
      for (final entry in [
        'Mimi Coffee',
        'Espresso',
        'Bole',
        '123',
      ].asMap().entries) {
        await t.enterText(fields.at(entry.key), entry.value);
      }
      await press(t, find.text('Save shop'));
      expect(find.text('Use 9 digits starting with 7 or 9'), findsOneWidget);
      await t.enterText(fields.at(3), '912345678');
      await press(t, find.text('Business hours'));
      await press(t, find.text('Monday'));
      await press(t, find.text('Save'));
      await press(t, find.text('Save shop'));
      final shop = Directory(d.prefs).spots.last;
      expect(shop.name, 'Mimi Coffee');
      expect(shop.hours.first, 'Closed');
      await press(t, find.text('Explore'));
      expect(find.text(shop.name), findsOneWidget);
    },
  );
  testWidgets('Narrow layout and dark mode', (t) async {
    final d = await start(t, width: 320);
    await press(t, find.text('Profile'));
    await press(t, find.text('Dark mode'));
    expect(Directory(d.prefs).dark, isTrue);
  });

  testWidgets('Studio visibility controls discovery and saved spots', (
    t,
  ) async {
    final d = await start(t, width: 1024);
    await press(t, find.byTooltip('Save Habesha Excellence'));
    await press(t, find.text('Studio'));
    await press(t, find.text('Visible in Explore').first);
    await press(t, find.widgetWithText(NavigationDestination, 'Saved'));
    expect(find.text('Build your own guide'), findsOneWidget);
    expect(Directory(d.prefs).shops.first.live, isFalse);
    await press(t, find.text('Studio'));
    await press(t, find.text('Hidden'));
    await press(t, find.widgetWithText(NavigationDestination, 'Saved'));
    expect(find.text('Habesha Excellence'), findsOneWidget);
  });
  testWidgets('Amharic and Oromo navigation persist', (t) async {
    final d = await start(t, width: 360);
    await press(t, find.text('Profile'));
    await press(t, find.text('English'));
    await press(t, find.text('አማርኛ').last);
    expect(find.text('ያስሱ'), findsOneWidget);
    await press(t, find.text('አማርኛ'));
    await press(t, find.text('Afaan Oromoo').last);
    expect(find.text('Kuufame'), findsOneWidget);
    expect(Directory(d.prefs).language, 2);
  });
}
