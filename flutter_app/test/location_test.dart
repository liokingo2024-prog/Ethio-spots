import 'dart:convert';

import 'package:ethio_spots/directory.dart';
import 'package:ethio_spots/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Location extends GeolocatorPlatform {
  bool denied = false;
  int requests = 0;
  double latitude = 9.03;
  double longitude = 38.78;
  double accuracy = 5;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.denied;

  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return denied
        ? LocationPermission.deniedForever
        : LocationPermission.whileInUse;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => Position(
    longitude: longitude,
    latitude: latitude,
    timestamp: DateTime(2026),
    accuracy: accuracy,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

Future<void> tap(WidgetTester t, Finder finder) async {
  if (finder.hitTestable().evaluate().isEmpty) {
    await Scrollable.ensureVisible(t.element(finder), alignment: .5);
  }
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pumpAndSettle();
}

void main() {
  late _Location gps;
  late Directory d;
  setUp(() async {
    final previous = GeolocatorPlatform.instance;
    GeolocatorPlatform.instance = gps = _Location();
    addTearDown(() => GeolocatorPlatform.instance = previous);
    SharedPreferences.setMockInitialValues({});
    d = Directory(await SharedPreferences.getInstance());
  });

  test(
    'restore old sample pins without overwriting edits or guessing unknown positions',
    () async {
      final old = d.spots
          .take(4)
          .map(
            (shop) => shop.toJson()
              ..remove('hasPin')
              ..remove('latitude')
              ..remove('longitude'),
          )
          .toList();
      old[1].addAll({'latitude': 9.0192, 'longitude': 38.7525});
      old[2].addAll({'latitude': '9.01', 'longitude': '38.71'});
      old[3]['name'] = 'My shop';
      await d.prefs.setString(
        'directory.v1',
        jsonEncode({
          'spots': old,
          'views': {'entoto': 7},
          'saved': ['entoto'],
          'reviews': [],
        }),
      );
      final restored = Directory(d.prefs);
      expect(restored.spots[0].latitude, 9.0815);
      expect(restored.spots[1].latitude, 9.034);
      expect(restored.spots[2].longitude, 38.71);
      expect(restored.spots[3].hasPin, isFalse);
      expect(restored.saved, contains('entoto'));
      expect(restored.views['entoto'], 7);
      await restored.persist();
      expect(Directory(d.prefs).spots.first.hasPin, isTrue);
    },
  );

  testWidgets(
    'save an explicit city-center pin from Location and restore on reload',
    (t) async {
      final s = d.shops.firstWhere((s) => !s.hasPin);
      await t.pumpWidget(MaterialApp(home: Details(d, s)));
      await t.pumpAndSettle();
      await tap(t, find.text('Location'));
      expect(find.byType(MapView), findsOneWidget);
      expect(gps.requests, 0);
      await tap(t, find.text('Set shop pin'));
      await tap(t, find.text('Save pin'));
      expect(find.text('Show route'), findsOneWidget);
      final saved = Directory(
        d.prefs,
      ).spots.firstWhere((spot) => spot.id == s.id);
      expect(saved.hasPin, isTrue);
      expect(saved.pin!.latitude, MapPoint.cityCenter.latitude);
      expect(saved.pin!.longitude, MapPoint.cityCenter.longitude);
    },
  );

  testWidgets(
    'My location in My listings saves a new shop and renders its pin after reload',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => open(context, Editor(d)),
                child: const Text('New'),
              ),
            ),
          ),
        ),
      );
      await tap(t, find.text('New'));
      Finder field(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextFormField),
      );
      await t.enterText(field('Shop name'), 'Cafe');
      await tap(t, find.text('Next'));
      await tap(t, find.text('Next'));
      await t.enterText(field('Description'), 'Local coffee');
      await tap(t, find.text('Next'));
      await t.enterText(field('Address or landmark'), 'Bole');
      await tap(t, find.text('Shop location'));
      expect(gps.requests, 0);
      await tap(t, find.byTooltip('My location'));
      expect(gps.requests, 1);
      expect(find.text('9.0300° N, 38.7800° E'), findsOneWidget);
      await tap(t, find.text('Save pin'));
      await tap(t, find.text('Next'));
      await tap(t, find.text('Next'));
      await t.enterText(field('Phone'), '911222333');
      await tap(t, find.text('Save listing'));
      final saved = Directory(d.prefs);
      final s = saved.spots.last;
      expect(s.name, 'Cafe');
      expect(s.pin!.latitude, 9.03);
      expect(s.pin!.longitude, 38.78);
      await t.pumpWidget(
        MaterialApp(key: UniqueKey(), home: Details(saved, s)),
      );
      await t.pumpAndSettle();
      await tap(t, find.text('Location'));
      expect(find.text('9.0300° N, 38.7800° E'), findsOneWidget);
      expect(find.text('Show route'), findsOneWidget);
      expect(gps.requests, 1);
    },
  );

  testWidgets(
    'device pin is a temporary origin and never moves the destination',
    (t) async {
      final s = d.spots.first;
      await t.pumpWidget(MaterialApp(home: Details(d, s)));
      await t.pumpAndSettle();
      await tap(t, find.text('Location'));
      await tap(t, find.byTooltip('Full screen'));
      await tap(t, find.byTooltip('My location'));
      await tap(t, find.byTooltip('Exit full screen'));
      final map = t.widget<MapView>(find.byType(MapView));
      expect(map.start!.latitude, 9.03);
      expect(map.latitude, 9.0815);
      expect(map.road, isEmpty);
      expect(s.pin!.latitude, 9.0815);
      expect(find.text('My location'), findsOneWidget);
      expect(find.text('Show route'), findsOneWidget);
    },
  );

  testWidgets(
    'denied GPS leaves the manual picker usable and panning updates the pin',
    (t) async {
      gps.denied = true;
      await t.pumpWidget(
        const MaterialApp(home: MapPickerPage(latitude: 9, longitude: 38)),
      );
      await t.pumpAndSettle();
      await tap(t, find.byTooltip('My location'));
      expect(find.textContaining('Allow location access'), findsOneWidget);
      expect(t.widget<MapView>(find.byType(MapView)).longitude, 38);
      await t.drag(find.byType(MapView), const Offset(80, 0));
      await t.pumpAndSettle();
      expect(t.widget<MapView>(find.byType(MapView)).longitude, lessThan(38));
    },
  );

  testWidgets(
    'a coarse browser fix is marked approximate with its radius in directions',
    (t) async {
      gps.accuracy = 1200;
      final s = d.spots.first;
      await t.pumpWidget(MaterialApp(home: Details(d, s)));
      await t.pumpAndSettle();
      await tap(t, find.text('Location'));
      await tap(t, find.byTooltip('My location'));
      expect(find.text('My location · ±1.2 km'), findsOneWidget);
      expect(
        find.textContaining('Approximate location (within ±1.2 km)'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(MapView),
          matching: find.text('±1.2 km'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the picker zooms out so the accuracy circle fits on the map',
    (t) async {
      gps.accuracy = 1200;
      await t.pumpWidget(
        const MaterialApp(home: MapPickerPage(latitude: 9, longitude: 38)),
      );
      await t.pumpAndSettle();
      await tap(t, find.byTooltip('My location'));
      expect(find.text('9.0300° N, 38.7800° E'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MapView),
          matching: find.text('±1.2 km'),
        ),
        findsOneWidget,
      );
      final tiles = t
          .widgetList<Image>(find.byType(Image))
          .map((image) => image.key)
          .whereType<ValueKey<String>>()
          .map((key) => key.value)
          .where((key) => key.startsWith('tile-'))
          .toList();
      expect(tiles, isNotEmpty);
      expect(tiles.every((key) => key.startsWith('tile-13-')), isTrue);
      // Tapping the map picks a manual spot, which drops the device radius.
      await t.tapAt(t.getRect(find.byType(MapView)).center + const Offset(30, 0));
      await t.pumpAndSettle();
      expect(find.text('±1.2 km'), findsNothing);
    },
  );

  testWidgets(
    'a network-level fix is rejected, the picked spot becomes My location and is reused',
    (t) async {
      gps.accuracy = 599000;
      final s = d.spots.first;
      await t.pumpWidget(MaterialApp(home: Details(d, s)));
      await t.pumpAndSettle();
      await tap(t, find.text('Location'));
      await tap(t, find.byTooltip('My location'));
      expect(gps.requests, 1);
      expect(find.text('Your location'), findsOneWidget);
      expect(find.textContaining('within ±599 km'), findsOneWidget);
      expect(d.myLocation, isNull);
      await t.tapAt(t.getRect(find.byType(MapView)).center + const Offset(40, 0));
      await t.pumpAndSettle();
      await tap(t, find.text('Save pin'));
      expect(find.text('Show route'), findsOneWidget);
      final saved = d.myLocation!;
      expect(saved.latitude, closeTo(9.0192, .01));
      expect(saved.longitude, greaterThan(38.7525));
      expect(Directory(d.prefs).myLocation!.longitude, saved.longitude);
      expect(find.text('Using your saved location.'), findsOneWidget);
      // My location now uses the saved spot without asking the browser again.
      await tap(t, find.byTooltip('My location'));
      expect(gps.requests, 1);
      expect(find.text('Your location'), findsNothing);
      expect(find.text('My location'), findsOneWidget);
      // A fresh session restores the saved spot and still skips the browser.
      final restored = Directory(d.prefs);
      await t.pumpWidget(
        MaterialApp(key: UniqueKey(), home: Details(restored, restored.spots.first)),
      );
      await t.pumpAndSettle();
      await tap(t, find.text('Location'));
      await tap(t, find.byTooltip('My location'));
      expect(gps.requests, 1);
      expect(find.text('My location'), findsOneWidget);
      expect(
        t.widget<MapView>(find.byType(MapView)).start!.latitude,
        closeTo(saved.latitude, 1e-9),
      );
    },
  );

  testWidgets(
    'the full screen map paints an opaque surface over the page underneath',
    (t) async {
      final s = d.spots.first;
      await t.pumpWidget(MaterialApp(home: Details(d, s)));
      await t.pumpAndSettle();
      await tap(t, find.text('Location'));
      await tap(t, find.byTooltip('Full screen'));
      final tile = find.ancestor(
        of: find.byTooltip('Change starting point'),
        matching: find.byType(ListTile),
      );
      expect(tile, findsOneWidget);
      final scaffold = t.widget<Scaffold>(
        find.ancestor(of: tile, matching: find.byType(Scaffold)).first,
      );
      expect(scaffold.backgroundColor, isNotNull);
      expect(scaffold.backgroundColor!.a, 1.0);
    },
  );
}
