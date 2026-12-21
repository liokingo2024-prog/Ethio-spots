import 'dart:convert';

import 'package:ethio_spots/ai_api.dart';
import 'package:ethio_spots/directory.dart';
import 'package:ethio_spots/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const base = 'https://gateway.example.org/api/v1';
const selected = 'my-team/chat-8b:free';

http.Response completion() => http.Response(
  jsonEncode({
    'choices': [
      {
        'message': {'content': '```json\n{"ok":true}\n```'},
      },
    ],
  }),
  200,
);

Future<Directory> start(
  WidgetTester t, {
  required AiApi api,
  double width = 390,
}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  final d = Directory(await SharedPreferences.getInstance(), api: api);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: Settings(d))));
  await t.pumpAndSettle();
  return d;
}

Future<void> press(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  test(
    'model list and completion use the same custom prefix and bearer key',
    () async {
      final server = OpenAiServer('$base///', 'a-test-token');
      final api = AiApi(
        createClient: () => MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer a-test-token');
          expect(request.url.hasQuery, isFalse);
          if (request.method == 'GET') {
            expect(request.url.toString(), '$base/models');
            expect(request.body, isEmpty);
            return http.Response(
              '{"data":[{"id":"z"},{"id":"$selected"},{"id":"z"},null,{"id":1},{"id":" "},{}]}',
              200,
            );
          }
          expect(request.url.toString(), '$base/chat/completions');
          final body = jsonDecode(request.body);
          expect(body['model'], selected);
          expect(body.containsKey('response_format'), isFalse);
          return completion();
        }),
      );
      expect(await api.fetchModels(server), [selected, 'z']);
      final connection = server.selectModel('old').withModel(selected);
      await api.test(connection);
    },
  );

  test(
    'base URLs reject credentials, insecure hosts and endpoint suffixes',
    () {
      for (final url in [
        '',
        'file:///local',
        'http://api.example.org',
        'https://user:pass@provider.net',
        '$base?token=secret',
        '$base#frag',
        '$base/chat/completions/',
        '$base/models',
      ]) {
        expect(() => OpenAiServer(url, 'token'), throwsA(isA<AiError>()));
      }
      expect(
        () => OpenAiServer(OpenAiServer.defaultUrl, ''),
        throwsA(isA<AiError>()),
      );
      expect(
        OpenAiServer('http://localhost:11434/v1/', '').baseUrl,
        'http://localhost:11434/v1',
      );
    },
  );

  test(
    'model discovery reports empty, malformed and unavailable lists',
    () async {
      for (final response in [
        http.Response('{"data":[]}', 200),
        http.Response('invalid', 200),
        http.Response('private', 401),
      ]) {
        final api = AiApi(
          createClient: () => MockClient((_) async => response),
        );
        await expectLater(
          api.fetchModels(OpenAiServer(base, 'token')),
          throwsA(isA<AiError>()),
        );
      }
    },
  );

  testWidgets(
    'choose a fetched model, reconnect, and isolate a changed base URL',
    (t) async {
      final requests = <http.Request>[];
      final d = await start(
        t,
        width: 320,
        api: AiApi(
          createClient: () => MockClient((req) async {
            requests.add(req);
            if (req.method == 'GET') {
              return http.Response(
                '{"data":[{"id":"$selected"},{"id":"other"}]}',
                200,
              );
            }
            return completion();
          }),
        ),
      );
      d.configureAi(null);
      await t.pumpAndSettle();
      await press(t, find.text('AI settings'));
      await press(t, find.byType(DropdownButtonFormField<AiProvider>));
      await press(t, find.text('OpenAI compatible').last);
      final fields = find.byType(TextField);
      expect(
        t.widget<TextField>(fields.first).controller!.text,
        OpenAiServer.defaultUrl,
      );
      await t.enterText(fields.first, base);
      await t.enterText(fields.at(1), 'new-key');
      await t.enterText(fields.at(2), '');
      await press(t, find.text('Fetch models'));
      await t.enterText(find.byType(TextField).last, '8B');
      await t.pumpAndSettle();
      expect(find.text('other'), findsNothing);
      await press(t, find.text(selected));
      expect(t.widget<TextField>(fields.at(2)).controller!.text, selected);
      await press(t, find.text('Test and connect'));
      expect(d.connection!.model, selected);
      expect(requests.last.url.toString(), '$base/chat/completions');
      expect(requests.last.headers['Authorization'], 'Bearer new-key');
      await press(t, find.text('AI settings'));
      expect(t.widget<TextField>(fields.first).controller!.text, base);
      await press(t, find.text('Fetch models'));
      expect(requests.last.headers['Authorization'], 'Bearer new-key');
      await press(t, find.text('other'));
      await t.enterText(fields.first, 'https://second.example.org/api/v1');
      await t.pumpAndSettle();
      await press(t, find.text('Fetch models'));
      expect(requests.last.url.host, 'second.example.org');
      expect(requests.last.headers['Authorization'], isNull);
      await press(t, find.text(selected));
    },
  );

  testWidgets('manual IDs work when the server lacks model discovery', (
    t,
  ) async {
    final d = await start(
      t,
      api: AiApi(
        createClient: () => MockClient(
          (req) async => req.method == 'GET'
              ? http.Response('unsupported', 404)
              : completion(),
        ),
      ),
    );
    d.configureAi(OpenAiServer(base, 'token').selectModel('previous'));
    await t.pumpAndSettle();
    await press(t, find.text('AI settings'));
    await press(t, find.text('Fetch models'));
    expect(find.textContaining('manually'), findsOneWidget);
    await t.enterText(find.byType(TextField).at(2), selected);
    await press(t, find.text('Test and connect'));
    expect(d.connection!.model, selected);
  });
}
