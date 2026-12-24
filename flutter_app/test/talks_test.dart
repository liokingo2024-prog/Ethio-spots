import 'package:ethio_spots/directory.dart';
import 'package:ethio_spots/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('openTalk reuses the thread for the same listing', () async {
    SharedPreferences.setMockInitialValues({});
    final d = Directory(await SharedPreferences.getInstance());
    final entoto = d.spots.firstWhere((s) => s.id == 'entoto');
    final tomoca = d.spots.firstWhere((s) => s.id == 'tomoca');

    final first = (await d.openTalk(entoto))!;
    final again = (await d.openTalk(entoto))!;
    expect(again.id, first.id);
    expect(d.talks, hasLength(1));

    final second = (await d.openTalk(tomoca))!;
    expect(second.id, isNot(first.id));
    expect(d.talks, hasLength(2));
    expect(second.listingName, 'Tomoca Coffee');
  });

  test('Talk keeps messages sorted oldest first', () {
    final talk = Talk(
      id: 't1',
      listingId: 'tomoca',
      customerId: 'c1',
      listingName: 'Tomoca Coffee',
      customerName: 'Me',
      messages: [
        TalkMessage(id: 'new', senderId: 'local', body: 'Newest', at: 3000),
        TalkMessage(id: 'old', senderId: 'shop-1', body: 'Oldest', at: 1000),
        TalkMessage(id: 'mid', senderId: 'local', body: 'Middle', at: 2000),
      ],
    );
    expect(talk.messages.map((m) => m.id), ['old', 'mid', 'new']);
    expect(talk.lastMessage?.body, 'Newest');
  });

  test('incoming realtime messages merge once and stay sorted', () async {
    SharedPreferences.setMockInitialValues({});
    final d = Directory(await SharedPreferences.getInstance());
    final tomoca = d.spots.firstWhere((s) => s.id == 'tomoca');
    final talk = (await d.openTalk(tomoca))!;
    final reply = TalkMessage(
      id: 'remote-2',
      senderId: 'shop-1',
      body: 'Yes, we do.',
      at: 2000,
    );
    final earlier = TalkMessage(
      id: 'local-1',
      senderId: 'local',
      body: 'Do you have macchiato?',
      at: 1000,
    );

    expect(d.applyIncomingMessage('missing', reply), isFalse);
    expect(talk.messages, isEmpty);
    expect(d.applyIncomingMessage(talk.id, reply), isTrue);
    expect(d.applyIncomingMessage(talk.id, reply), isTrue);
    expect(d.applyIncomingMessage(talk.id, earlier), isTrue);
    expect(talk.messages.map((m) => m.id), ['local-1', 'remote-2']);
    expect(talk.lastMessage?.body, 'Yes, we do.');
    expect(d.talks, hasLength(1));
  });

  test('talk messages ignore blanks, persist offline and clear on sign out', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final d = Directory(prefs);
    final tomoca = d.spots.firstWhere((s) => s.id == 'tomoca');
    final talk = (await d.openTalk(tomoca))!;

    expect(await d.sendTalkMessage(talk, '   '), isFalse);
    expect(talk.messages, isEmpty);
    expect(await d.sendTalkMessage(talk, '  Do you have macchiato?  '), isTrue);
    expect(talk.messages.single.body, 'Do you have macchiato?');
    expect(talk.messages.single.senderId, 'local');
    expect(talk.lastMessage?.body, 'Do you have macchiato?');

    final reloaded = Directory(prefs);
    expect(reloaded.talks, hasLength(1));
    expect(reloaded.talks.single.listingName, 'Tomoca Coffee');
    expect(
      reloaded.talks.single.messages.single.body,
      'Do you have macchiato?',
    );

    await reloaded.signOut();
    expect(reloaded.talks, isEmpty);
    expect(Directory(prefs).talks, isEmpty);
  });

  testWidgets('Talk on details opens a chat and reuses the same thread', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final d = Directory(prefs);
    final entoto = d.spots.firstWhere((s) => s.id == 'entoto');
    await t.pumpWidget(MaterialApp(home: Details(d, entoto)));
    await t.pumpAndSettle();

    expect(find.text('Ask about this spot'), findsNothing);
    await t.tap(find.text('Talk'));
    await t.pumpAndSettle();
    expect(find.byType(TalkPage), findsOneWidget);
    expect(find.text('No messages yet'), findsOneWidget);
    expect(d.talks, hasLength(1));

    await t.enterText(find.byType(TextField), 'Hello, when do you close?');
    await t.tap(find.byTooltip('Send message'));
    await t.pumpAndSettle();
    expect(find.text('Hello, when do you close?'), findsOneWidget);
    expect(find.text('No messages yet'), findsNothing);

    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Talk'));
    await t.pumpAndSettle();
    expect(find.byType(TalkPage), findsOneWidget);
    expect(find.text('Hello, when do you close?'), findsOneWidget);
    expect(d.talks, hasLength(1));
  });

  testWidgets('Composer send button dims when empty and lights up while typing', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final d = Directory(await SharedPreferences.getInstance());
    final tomoca = d.spots.firstWhere((s) => s.id == 'tomoca');
    final talk = (await d.openTalk(tomoca))!;
    await t.pumpWidget(MaterialApp(home: TalkPage(d, talk)));
    await t.pumpAndSettle();
    final send = find.byTooltip('Send message');
    final button = find.ancestor(of: send, matching: find.byType(IconButton));
    final scheme = Theme.of(t.element(find.byType(TalkPage))).colorScheme;
    Color? background() =>
        t.widget<IconButton>(button).style?.backgroundColor?.resolve({});
    expect(background(), isNot(scheme.primary));
    await t.enterText(find.byType(TextField), 'Hi');
    await t.pump();
    expect(background(), scheme.primary);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
    await t.tap(send);
    await t.pumpAndSettle();
    expect(background(), isNot(scheme.primary));
    expect(find.text('Hi'), findsOneWidget);
  });

  testWidgets(
    'Chat renders oldest messages at the top and newest at the bottom',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final d = Directory(await SharedPreferences.getInstance());
      final tomoca = d.spots.firstWhere((s) => s.id == 'tomoca');
      final talk = (await d.openTalk(tomoca))!;
      talk.messages.addAll([
        TalkMessage(id: 'new', senderId: 'local', body: 'Newest', at: 3000),
        TalkMessage(id: 'old', senderId: 'shop-1', body: 'Oldest', at: 1000),
        TalkMessage(id: 'mid', senderId: 'local', body: 'Middle', at: 2000),
      ]);

      await t.pumpWidget(MaterialApp(home: TalkPage(d, talk)));
      await t.pumpAndSettle();
      final oldest = t.getCenter(find.text('Oldest')).dy;
      final middle = t.getCenter(find.text('Middle')).dy;
      final newest = t.getCenter(find.text('Newest')).dy;
      expect(oldest, lessThan(middle));
      expect(middle, lessThan(newest));
    },
  );

  testWidgets('Talks tab lists conversations and opens the chat', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final d = Directory(await SharedPreferences.getInstance());
    final tomoca = d.spots.firstWhere((s) => s.id == 'tomoca');
    final entoto = d.spots.firstWhere((s) => s.id == 'entoto');
    final talk = (await d.openTalk(tomoca))!;
    await d.sendTalkMessage(talk, 'Do you have macchiato?');
    await d.openTalk(entoto);

    await t.pumpWidget(MaterialApp(home: Scaffold(body: Talks(d))));
    await t.pumpAndSettle();
    expect(find.text('Tomoca Coffee'), findsOneWidget);
    expect(find.text('Entoto Park'), findsOneWidget);
    expect(find.textContaining('You: Do you have macchiato?'), findsOneWidget);
    expect(find.text('Say hello'), findsOneWidget);

    await t.tap(find.text('Tomoca Coffee'));
    await t.pumpAndSettle();
    expect(find.byType(TalkPage), findsOneWidget);
    expect(find.text('Do you have macchiato?'), findsOneWidget);
    expect(find.text('Coffee · Piazza'), findsOneWidget);
  });

  testWidgets('Empty Talks tab explains how to start a chat', (t) async {
    SharedPreferences.setMockInitialValues({});
    final d = Directory(await SharedPreferences.getInstance());
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Talks(d))));
    await t.pumpAndSettle();
    expect(find.text('No talks yet'), findsOneWidget);
    expect(find.textContaining('tap Talk'), findsOneWidget);
  });

  testWidgets('Owners see incoming talks and can reply', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final d = Directory(await SharedPreferences.getInstance());
    final talk = Talk(
      id: 'talk-1',
      listingId: 'habesha',
      customerId: 'customer-1',
      listingName: 'Habesha Excellence',
      customerName: 'Almaz Tesfaye',
      createdAt: 1000,
      messages: [
        TalkMessage(
          id: 'm1',
          senderId: 'customer-1',
          body: 'Do you have vegan options?',
          at: 2000,
        ),
      ],
    );
    d.talks.add(talk);

    await t.pumpWidget(MaterialApp(home: Scaffold(body: Talks(d))));
    await t.pumpAndSettle();
    expect(find.text('Almaz Tesfaye'), findsOneWidget);
    expect(
      find.textContaining('Habesha Excellence · Do you have vegan options?'),
      findsOneWidget,
    );

    await t.tap(find.text('Almaz Tesfaye'));
    await t.pumpAndSettle();
    expect(find.byType(TalkPage), findsOneWidget);
    expect(find.text('Habesha Excellence'), findsOneWidget);

    await t.enterText(find.byType(TextField), 'Yes, the misir wot is vegan.');
    await t.tap(find.byTooltip('Send message'));
    await t.pumpAndSettle();
    expect(find.text('Yes, the misir wot is vegan.'), findsOneWidget);
    expect(talk.messages, hasLength(2));
    expect(talk.messages.last.senderId, 'local');
  });

  testWidgets('Wide screens show the talk list and open chat side by side', (
    t,
  ) async {
    t.view.physicalSize = const Size(1440, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final d = Directory(await SharedPreferences.getInstance());
    final tomoca = d.spots.firstWhere((s) => s.id == 'tomoca');
    final entoto = d.spots.firstWhere((s) => s.id == 'entoto');
    final talk = (await d.openTalk(tomoca))!;
    await d.sendTalkMessage(talk, 'Do you have macchiato?');
    await d.openTalk(entoto);

    await t.pumpWidget(MaterialApp(home: Scaffold(body: Talks(d))));
    await t.pumpAndSettle();
    expect(find.byType(TalkPage), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);

    await t.tap(find.text('Tomoca Coffee').first);
    await t.pumpAndSettle();
    expect(find.text('Do you have macchiato?'), findsOneWidget);

    await t.tap(find.text('Entoto Park').first);
    await t.pumpAndSettle();
    expect(find.byType(TalkPage), findsOneWidget);
    expect(find.text('Do you have macchiato?'), findsNothing);
    expect(find.text('No messages yet'), findsOneWidget);

    await t.enterText(find.byType(TextField), 'Hello, when do you close?');
    await t.tap(find.byTooltip('Send message'));
    await t.pumpAndSettle();
    expect(find.text('Hello, when do you close?'), findsOneWidget);
    expect(
      d.talks.firstWhere((talk) => talk.listingId == 'entoto').messages.last.body,
      'Hello, when do you close?',
    );
  });

  testWidgets('Wide screens prompt to pick a conversation when there are none', (
    t,
  ) async {
    t.view.physicalSize = const Size(1440, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final d = Directory(await SharedPreferences.getInstance());
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Talks(d))));
    await t.pumpAndSettle();
    expect(find.text('No talks yet'), findsOneWidget);
    expect(find.text('Select a conversation'), findsOneWidget);
    expect(find.byType(TalkPage), findsNothing);
  });
}
