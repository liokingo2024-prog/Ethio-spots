import 'dart:convert';

import 'package:ethio_spots/directions.dart';
import 'package:ethio_spots/directory.dart';
import 'package:ethio_spots/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final coffee = Spot(
  'coffee',
  'Tomoca',
  'Coffee',
  'Piazza',
  '',
  0,
  latitude: 9.034,
  longitude: 38.744,
);
final museum = Spot(
  'museum',
  'Museum',
  'Culture',
  'Arat Kilo',
  '',
  0,
  latitude: 9.0363,
  longitude: 38.76,
);
final unpinned = Spot('shop', 'Tea & Coffee', 'Coffee', 'Bole', '', 0);

void main() {
  testWidgets(
    'Location map expands, routes from a new pin and exits with Back',
    (t) async {
      t.view.physicalSize = const Size(360, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [ShopDirections(shop: coffee, details: true)],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final map = find.byType(MapView);
      final size = t.getSize(map);
      final state = t.state(map);
      expect(
        find.descendant(of: map, matching: find.text('Show route')),
        findsOneWidget,
      );
      await t.tap(find.byTooltip('Full screen'));
      await t.pumpAndSettle();
      expect(t.getSize(map).height, greaterThan(size.height * 2));
      expect(t.state(map), same(state));
      expect(find.byTooltip('Exit full screen'), findsOneWidget);
      await t.tap(find.text('Show route'));
      await t.pumpAndSettle();
      expect(find.text('Starting point'), findsOneWidget);
      expect(find.textContaining('both pins with OSRM'), findsOneWidget);
      await t.tapAt(t.getRect(map).center + const Offset(50, 40));
      await t.pumpAndSettle();
      await t.tap(find.text('Show route'));
      await t.pumpAndSettle();
      final start = t.widget<MapView>(map).start;
      expect(start, isNotNull);
      expect(find.byTooltip('Fit route'), findsOneWidget);
      expect(find.text('Retry route'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(t.getSize(map), size);
      expect(t.widget<MapView>(map).start, same(start));
      expect(find.text('Open in Google Maps'), findsOneWidget);
      await t.tap(find.byTooltip('Full screen'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Exit full screen'));
      await t.pumpAndSettle();
      expect(t.state(map), same(state));
    },
  );

  testWidgets(
    'map route button uses a known start without opening the picker',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [ShopDirections(shop: coffee, from: museum)],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Show route'));
      await t.pumpAndSettle();
      expect(find.byType(MapPickerPage), findsNothing);
      expect(find.text('Retry route'), findsOneWidget);
      expect(find.text('Open in Google Maps'), findsOneWidget);
    },
  );

  test('Google Maps gets the right endpoints and address fallback', () {
    final uri = googleDirections(coffee, from: museum);
    expect(uri.host, 'www.google.com');
    expect(uri.path, '/maps/dir/');
    expect(uri.queryParameters, {
      'api': '1',
      'origin': '9.0363,38.76',
      'destination': '9.034,38.744',
    });
    expect(
      googleDirections(coffee).queryParameters.containsKey('origin'),
      isFalse,
    );
    final params = googleDirections(
      unpinned,
      start: museum.pin,
    ).queryParameters;
    expect(params['destination'], 'Tea & Coffee, Bole, Addis Ababa, Ethiopia');
    expect(params['origin'], '9.0363,38.76');
  });

  test(
    'OSRM uses longitude first, decodes the road and estimates time',
    () async {
      final route = await http.runWithClient(
        () => DrivingRoute.fetch(museum.pin!, coffee.pin!),
        () => MockClient((request) async {
          expect(request.url.host, 'router.project-osrm.org');
          expect(
            request.url.path,
            '/route/v1/driving/38.760000,9.036300;38.744000,9.034000',
          );
          expect(request.url.queryParameters['geometries'], 'geojson');
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                {
                  'geometry': {
                    'type': 'LineString',
                    'coordinates': [
                      [38.76, 9.0363],
                      [38.751, 9.039],
                      [38.744, 9.034],
                    ],
                  },
                  'distance': 2550,
                  'duration': 176,
                },
              ],
            }),
            200,
          );
        }),
      );
      expect(route!.points[1].latitude, 9.039);
      expect(route.points[1].longitude, 38.751);
      expect(route.km, 2.55);
      expect(route.minutes, 3);
    },
  );

  test('unavailable and invalid routes fall back safely', () async {
    for (final response in [
      http.Response('', 503),
      http.Response('invalid', 200),
      http.Response('{"code":"NoRoute"}', 200),
      http.Response(
        '{"code":"Ok","routes":[{"distance":31,"duration":10,'
        '"geometry":{"type":"LineString","coordinates":[[0,0],[999,1]]}}]}',
        200,
      ),
    ]) {
      final route = await http.runWithClient(
        () => DrivingRoute.fetch(museum.pin!, coffee.pin!),
        () => MockClient((request) async => response),
      );
      expect(route, isNull);
    }
  });

  testWidgets(
    'choose a pin in a listing, pan and fit, keep the link on network error',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [ShopDirections(shop: coffee, details: true)],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byTooltip('Fit route'), findsNothing);
      await t.tap(find.text('Choose starting point'));
      await t.pumpAndSettle();
      await t.tap(find.text('Save pin'));
      await t.pumpAndSettle();
      expect(find.textContaining('in a straight line'), findsOneWidget);
      final map = find.byType(MapView);
      final a = find.descendant(of: map, matching: find.text('You'));
      final b = find.descendant(of: map, matching: find.text('Tomoca'));
      final original = t.getCenter(a);
      expect(t.getRect(map).contains(original), isTrue);
      expect(t.getRect(map).contains(t.getCenter(b)), isTrue);
      await t.drag(map, const Offset(80, 0));
      await t.pumpAndSettle();
      expect(t.getCenter(a), isNot(original));
      await t.tap(find.byTooltip('Zoom in'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Fit route'));
      await t.pumpAndSettle();
      expect(t.getCenter(a), original);
      await t.tap(find.text('Show driving route'));
      await t.pumpAndSettle();
      expect(find.text('Retry driving route'), findsOneWidget);
      expect(find.text('Open in Google Maps'), findsOneWidget);
      expect(t.widget<MapView>(map).road, isEmpty);
    },
  );

  testWidgets('unpinned shop shows an overview without a destination marker', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ShopDirections(shop: unpinned)),
      ),
    );
    expect(find.byType(MapView), findsOneWidget);
    expect(t.widget<MapView>(find.byType(MapView)).showPin, isFalse);
    expect(find.text('Addis Ababa overview'), findsOneWidget);
    expect(find.byTooltip('My location'), findsOneWidget);
    expect(find.text('Open in Google Maps'), findsOneWidget);
    expect(find.text('Show route'), findsNothing);
  });

  testWidgets('named chat route fits both markers on a small screen', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 248,
            child: ListView(
              children: [ShopDirections(shop: coffee, from: museum)],
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final rect = t.getRect(find.byType(MapView));
    expect(find.text('Museum'), findsOneWidget);
    for (final label in ['You', 'Tomoca']) {
      final marker = find.descendant(
        of: find.byType(MapView),
        matching: find.text(label),
      );
      expect(rect.contains(t.getCenter(marker)), isTrue);
    }
    expect(find.text('Show driving route'), findsOneWidget);
    await t.tap(find.text('Museum'));
    await t.pumpAndSettle();
    await t.tapAt(t.getRect(find.byType(MapView)).center + const Offset(60, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('Save pin'));
    await t.pumpAndSettle();
    expect(find.text('Your pin'), findsOneWidget);
    expect(
      t.widget<MapView>(find.byType(MapView)).start!.longitude,
      isNot(38.76),
    );
  });
}
