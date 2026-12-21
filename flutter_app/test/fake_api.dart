import 'dart:async';
import 'dart:convert';

import 'package:ethio_spots/ai_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final firebase = AiConnection(
  provider: AiProvider.firebase,
  url: 'https://example.org/shopAI',
);

typedef Payload = Map<String, dynamic>;

AiApi fakeApi(FutureOr<Payload> Function(Payload) reply) => AiApi(
  createClient: () => MockClient((request) async {
    final input = jsonDecode(utf8.decode(request.bodyBytes));
    return http.Response.bytes(
      utf8.encode(jsonEncode(await reply(input))),
      200,
    );
  }),
);
