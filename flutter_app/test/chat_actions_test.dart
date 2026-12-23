import 'dart:async';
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
  FutureOr<Payload> Function(Payload) reply, {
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
  );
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
  testWidgets('thinking shows real tool results, then collapses the history', (
    t,
  ) async {
    final first = Completer<Payload>();
    final second = Completer<Payload>();
    final last = Completer<Payload>();
    await mount(t, (request) {
      final results = request['toolResults'] as List?;
      if (results == null) return first.future;
      return results.length == 1 ? second.future : last.future;
    });
    await t.enterText(find.byType(TextField), 'Find coffee');
    await t.tap(find.byTooltip('Send'));
    await t.pump();
    expect(find.text('Thinking'), findsOneWidget);
    expect(find.text('Shop search'), findsNothing);
    await t.pump(const Duration(seconds: 1));
    expect(t.hasRunningAnimations, isTrue);
    first.complete(tool('search_shops', {'query': 'coffee'}));
    await t.pump();
    expect(find.text('Preparing a reply'), findsOneWidget);
    expect(find.text('Shop search'), findsOneWidget);
    second.complete({
      'toolCalls': [
        {
          'name': 'get_shop_reviews',
          'arguments': {'shopId': 'tomoca'},
        },
        {'name': 'find_nearby_shops', 'arguments': <String, dynamic>{}},
      ],
    });
    await t.pump();
    expect(find.text('Reviews'), findsOneWidget);
    expect(find.text('Needs a pin'), findsOneWidget);
    last.complete({'answer': 'Select your location'});
    await t.pumpAndSettle();
    expect(find.text('Preparing a reply'), findsNothing);
    expect(find.text('Shop search'), findsNothing);
    await tap(t, find.text('3 tool calls'));
    expect(find.text('Shop search'), findsOneWidget);
    expect(find.text('Reviews'), findsOneWidget);
    expect(find.text('Needs a pin'), findsOneWidget);
    await tap(t, find.text('3 tool calls'));
    expect(find.text('Reviews'), findsNothing);
  });

  testWidgets('reduced motion stops dots, retry replaces activity in place', (
    t,
  ) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final retry = Completer<Payload>();
    int calls = 0;
    await mount(
      t,
      (_) => switch (++calls) {
        1 => tool('get_shop_details', {'shopId': 'missing'}),
        2 => {'answer': 'No results'},
        _ => retry.future,
      },
    );
    await submit(t, 'Look up a shop');
    await tap(t, find.text('1 tool call'));
    expect(find.text('Unavailable'), findsOneWidget);
    await tap(t, find.byTooltip('Retry response'));
    expect(find.text('Look up a shop'), findsOneWidget);
    expect(find.text('Thinking'), findsOneWidget);
    expect(t.hasRunningAnimations, isFalse);
    retry.complete({'answer': 'Which shop?'});
    await t.pumpAndSettle();
    expect(find.text('Which shop?'), findsOneWidget);
    expect(find.text('1 tool call'), findsNothing);
    expect(find.text('Thinking'), findsNothing);
  });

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
      await tap(t, find.byTooltip('Edit message').last);
      await t.enterText(find.byType(TextFormField), 'Changed');
      await tap(t, find.text('Send'));
      expect(requests.last['question'], 'Changed');
      expect(requests.last['history'].single['question'], 'First');
      expect(find.text('Second'), findsNothing);
      expect(find.text('Response 3'), findsOneWidget);
      await tap(t, find.byTooltip('Retry response').last);
      expect(requests.last['question'], 'Changed');
      expect(requests.last['history'].single['question'], 'First');
      expect(find.text('Response 3'), findsNothing);
      expect(find.text('Response 4'), findsOneWidget);
      await tap(t, find.byTooltip('Delete exchange').first);
      await tap(t, find.text('Cancel'));
      expect(find.text('First'), findsOneWidget);
      await tap(t, find.byTooltip('Delete exchange').first);
      await tap(t, find.text('Delete'));
      await submit(t, 'More');
      expect(requests.last['history'].single['question'], 'Changed');
    },
  );

  testWidgets('a tool call wrapped in the answer text runs as a tool', (
    t,
  ) async {
    await mount(
      t,
      (request) => request.containsKey('toolResults')
          ? {'answer': 'Found coffee'}
          : {
              'answer':
                  '{"toolCalls":[{"name":"search_shops",'
                  '"arguments":{"query":"coffee"}}],"answer":"","shopIds":[]}',
            },
    );
    await submit(t, 'Find coffee');
    await t.pumpAndSettle();
    expect(find.text('Found coffee'), findsOneWidget);
    expect(find.textContaining('toolCalls'), findsNothing);
    expect(find.text('1 tool call'), findsOneWidget);
  });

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

  testWidgets(
    'an edited named start stays with its directions after a follow-up',
    (t) async {
      await mount(t, (request) {
        if (request['question'] == 'More') return {'answer': 'More results'};
        if (request.containsKey('toolResults')) return {'answer': 'Your route'};
        return tool('get_directions', {
          'shopId': 'tomoca',
          'fromShopId': 'museum',
        });
      });
      await submit(t, 'From the museum to Tomoca');
      await tap(t, find.text('National Museum'));
      await t.tapAt(
        t.getRect(find.byType(MapView)).center + const Offset(-40, 0),
      );
      await t.pumpAndSettle();
      await tap(t, find.text('Save pin'));
      expect(find.text('Your pin'), findsOneWidget);
      await submit(t, 'More');
      expect(find.text('More results'), findsOneWidget);
      expect(find.text('Your pin'), findsOneWidget);
    },
  );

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
    expect(t.widget<MapView>(find.byType(MapView)).start, isNotNull);
    expect(find.text('Open in Google Maps'), findsOneWidget);
    expect(find.text('Show driving route'), findsOneWidget);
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
      await tap(t, find.text('1 tool call'));
      expect(find.text('Listing changes'), findsOneWidget);
      expect(find.text('Drafted'), findsOneWidget);
      await tap(t, find.text('Review changes'));
      expect(d.shops.first.about, old.about);
      expect(find.text('Updated description'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(d.shops.first.about, old.about);
      await tap(t, find.text('Review changes'));
      await tap(t, find.text('Save listing'));
      expect(d.shops.first.about, 'Updated description');
      expect(d.shops.first.landmark, old.landmark);
      expect(d.shops.first.payments, old.payments);
      expect(find.text('Listing saved'), findsOneWidget);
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
    await tap(t, find.text('Save listing'));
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

  testWidgets('message actions sit under the user message, not the AI panel', (
    t,
  ) async {
    await mount(t, (_) => {'answer': 'Answer 1'});
    await submit(t, 'Hello');
    final panel = find.ancestor(
      of: find.text('Answer 1'),
      matching: find.byType(Panel),
    );
    expect(panel, findsOneWidget);
    for (final tooltip in [
      'Edit message',
      'Retry response',
      'Delete exchange',
    ]) {
      expect(find.byTooltip(tooltip), findsOneWidget);
      expect(
        find.descendant(of: panel, matching: find.byTooltip(tooltip)),
        findsNothing,
      );
    }
    final editY = t.getTopLeft(find.byTooltip('Edit message')).dy;
    expect(editY, lessThan(t.getTopLeft(panel).dy));
  });

  testWidgets('ask the shop card shows the drafted message and channels', (
    t,
  ) async {
    await mount(
      t,
      (request) => request.containsKey('toolResults')
          ? {'answer': 'I drafted a message for Bole Sook.'}
          : tool('ask_shop', {
              'shopId': 'bolesook',
              'message': 'Hello, do you have baby formula in stock today?',
            }),
    );
    await submit(t, 'Ask Bole Sook if they have baby formula');
    expect(find.text('I drafted a message for Bole Sook.'), findsOneWidget);
    expect(
      find.text('Message to Bole Sook & Pharmacy / ቦሌ ሱቅ'),
      findsOneWidget,
    );
    expect(
      find.text('Hello, do you have baby formula in stock today?'),
      findsOneWidget,
    );
    expect(find.text('Telegram'), findsOneWidget);
    expect(find.text('WhatsApp'), findsNothing);
    expect(find.text('Call'), findsOneWidget);
    expect(find.textContaining('press send there'), findsOneWidget);
    expect(find.byTooltip('Edit question'), findsOneWidget);
    expect(find.byTooltip('Copy question'), findsOneWidget);
    await tap(t, find.byTooltip('Edit question'));
    await t.enterText(
      find.byType(TextFormField),
      'Hello! Do you have baby formula?',
    );
    await tap(t, find.text('Update'));
    expect(find.text('Hello! Do you have baby formula?'), findsOneWidget);
    await tap(t, find.text('1 tool call'));
    expect(find.text('Ask shop'), findsOneWidget);
    expect(find.text('Drafted'), findsOneWidget);
  });

  testWidgets('chat history restores after restart and survives New chat', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 810);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = Directory(
      prefs,
      api: fakeApi((_) => {'answer': 'Answer 1'}),
    );
    await t.pumpWidget(MaterialApp(home: ShopAssistant(first)));
    await t.pumpAndSettle();
    await submit(t, 'Hello');
    expect(find.text('Answer 1'), findsOneWidget);
    expect(first.chatsFor('explore', null), hasLength(1));
    await t.pumpAndSettle();

    final second = Directory(
      prefs,
      api: fakeApi((_) => {'answer': 'Answer 2'}),
    );
    expect(second.chatsFor('explore', null), hasLength(1));
    expect(second.chatsFor('shop', 'tomoca'), isEmpty);
    await t.pumpWidget(MaterialApp(home: ShopAssistant(second)));
    await t.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Answer 1'), findsOneWidget);

    await tap(t, find.byTooltip('New chat'));
    expect(find.text('Hello'), findsNothing);
    expect(find.text('What would you like to find?'), findsOneWidget);
    expect(second.chatsFor('explore', null), hasLength(1));

    await tap(t, find.byTooltip('Chat history'));
    expect(find.textContaining('1 exchange'), findsOneWidget);
    await tap(t, find.text('Hello'));
    expect(find.text('Answer 1'), findsOneWidget);

    await tap(t, find.byTooltip('Chat history'));
    await tap(t, find.byTooltip('Delete chat'));
    expect(find.text('No previous chats yet.'), findsOneWidget);
    expect(second.chatsFor('explore', null), isEmpty);
  });
}
