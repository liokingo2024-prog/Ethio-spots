import 'dart:async';

import 'package:ethio_spots/ai_api.dart';

typedef Payload = Map<String, dynamic>;

AiApi fakeApi(FutureOr<Payload> Function(Payload) reply) => AiApi(
  invokeEdge: (body) async => reply({
    ...body['input'] as Payload,
    if (body.containsKey('tools')) 'tools': body['tools'],
    if (body.containsKey('toolResults')) 'toolResults': body['toolResults'],
  }),
);
