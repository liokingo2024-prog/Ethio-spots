import 'package:ethio_spots/directory.dart';
import 'package:ethio_spots/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';

Future<void> tap(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

Future<void> submit(WidgetTester t, String text) async {
  await t.enterText(find.byType(TextField), text);
  await tap(t, find.byTooltip('Send'));
}

Future<Directory> mount(
  WidgetTester t,
  Payload Function(Payload) reply, {
  bool owner = false,
}) async {
  t.view.physicalSize = const Size(360, 810);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  final d = Directory(
    await SharedPreferences.getInstance(),
    api: fakeApi(reply),
  )..configureAi(firebase);
  await t.pumpWidget(MaterialApp(home: ShopAssistant(d, owner: owner)));
  await t.pumpAndSettle();
  return d;
}

Payload tool(String name, Payload args) => {
  'toolCalls': [
    {'name': name, 'arguments': args},
  ],
};

void main() {
  testWidgets(
    'edit and retry replace one turn, delete removes it from future history',
    (t) async {
      final requests = <Payload>[];
      await mount(t, (body) {
        requests.add(body);
        return {'answer': 'Response ${requests.length}'};
      });
      await submit(t, 'First');
      await submit(t, 'Second');
      await tap(t, find.byTooltip('Edit message').first);
      await t.enterText(find.byType(TextFormField), 'Changed');
      await tap(t, find.text('Send'));
      expect(requests.last['question'], 'Changed');
      expect(requests.last['history'].single['question'], 'First');
      expect(find.text('Second'), findsNothing);
      expect(find.text('Response 3'), findsOneWidget);
      await tap(t, find.byTooltip('Retry response').first);
      expect(requests.last['question'], 'Changed');
      expect(requests.last['history'].single['question'], 'First');
      expect(find.text('Response 3'), findsNothing);
      expect(find.text('Response 4'), findsOneWidget);
      await tap(t, find.byTooltip('Delete exchange').last);
      await tap(t, find.text('Cancel'));
      expect(find.text('First'), findsOneWidget);
      await tap(t, find.byTooltip('Delete exchange').last);
      await tap(t, find.text('Delete'));
      await submit(t, 'More');
      expect(requests.last['history'].single['question'], 'Changed');
    },
  );

  testWidgets('failed retry preserves the old answer and can be retried', (
    t,
  ) async {
    int calls = 0;
    await mount(t, (_) {
      calls++;
      return calls == 2 ? {} : {'answer': 'Answer $calls'};
    });
    await submit(t, 'Hello');
    await tap(t, find.byTooltip('Retry response'));
    expect(find.text('Answer 1'), findsOneWidget);
    await tap(t, find.text('Retry'));
    expect(find.text('Answer 3'), findsOneWidget);
    expect(find.text('Answer 1'), findsNothing);
  });

  testWidgets('pin picker retries nearby search, directions require a tap', (
    t,
  ) async {
    await mount(t, (request) {
      if (request.containsKey('toolResults')) {
        return {'answer': 'Nearby results'};
      }
      return request['hasStartingPoint'] == true
          ? tool('get_directions', {'shopId': 'tomoca'})
          : tool('find_nearby_shops', {});
    });
    await submit(t, 'Take me to a nearby spot');
    await tap(t, find.text('Choose pin and retry'));
    expect(find.text('Starting point'), findsOneWidget);
    await tap(t, find.text('Save pin'));
    expect(find.text('Directions to Tomoca Coffee'), findsOneWidget);
  });

  testWidgets(
    'changes go through the editor and keep the rest of the listing',
    (t) async {
      final d = await mount(
        t,
        (request) => request.containsKey('toolResults')
            ? {'answer': 'Review the draft'}
            : tool('update_shop', {
                'shopId': 'habesha',
                'description': 'Updated description',
              }),
        owner: true,
      );
      final old = d.shops.first;
      await submit(t, 'Update my description');
      await tap(t, find.text('Review changes'));
      expect(d.shops.first.about, old.about);
      expect(find.text('Updated description'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(d.shops.first.about, old.about);
      await tap(t, find.text('Review changes'));
      await tap(t, find.text('Save shop'));
      expect(d.shops.first.about, 'Updated description');
      expect(d.shops.first.landmark, old.landmark);
      expect(d.shops.first.payments, old.payments);
      expect(find.text('Shop saved'), findsOneWidget);
    },
  );

  testWidgets('creation waits for the reviewed form, then uses the new shop', (
    t,
  ) async {
    final d = await mount(
      t,
      (request) => request.containsKey('toolResults')
          ? {'answer': 'Review this listing'}
          : tool('create_shop', {
              'name': 'Brown',
              'description': 'Roasts',
              'category': 'Coffee',
              'area': 'Bole',
              'phone': '911222333',
            }),
      owner: true,
    );
    final count = d.spots.length;
    await submit(t, 'Create Brown, phone 0911222333');
    await tap(t, find.text('Review new shop'));
    expect(d.spots.length, count);
    await tap(t, find.text('Save shop'));
    expect(d.spots.last.name, 'Brown');
    expect(d.spots.last.phone, '911222333');
    expect(find.text('Review new shop'), findsNothing);
  });

  testWidgets(
    'reply stays editable until approved, deleting chat leaves the reply',
    (t) async {
      final d = await mount(
        t,
        (request) => request.containsKey('toolResults')
            ? {'answer': 'Review my suggestion'}
            : tool('reply_to_review', {
                'shopId': 'habesha',
                'reviewId': 'r1',
                'reply': 'Thank you!',
              }),
        owner: true,
      );
      final review = d.forSpot(d.shops.first).first;
      await submit(t, 'Draft a reply');
      await tap(t, find.text('Review reply'));
      expect(review.reply, isEmpty);
      expect(find.textContaining(review.note), findsOneWidget);
      await t.enterText(find.byType(TextFormField), 'Thanks for coming!');
      await tap(t, find.text('Post reply'));
      expect(review.reply, 'Thanks for coming!');
      await tap(t, find.byTooltip('Delete exchange'));
      await tap(t, find.text('Delete'));
      expect(
        Directory(d.prefs).forSpot(d.shops.first).first.reply,
        'Thanks for coming!',
      );
    },
  );
}
