import 'package:ethio_spots/google_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('Auth returns to the Pages app without old codes or routes', () {
    final app = Uri.parse(
      'https://liokingo2024-prog.github.io/Ethio-spots/?code=old#/profile',
    );
    expect(
      authRedirect(app).toString(),
      'https://liokingo2024-prog.github.io/Ethio-spots/',
    );
    expect(
      authRedirect(app, recovery: true).toString(),
      'https://liokingo2024-prog.github.io/Ethio-spots/?recovery=1',
    );
    expect(
      authRedirect(Uri.parse('http://localhost:3999/#/')).toString(),
      'http://localhost:3999/',
    );
  });

  test('Recognize cancelled OAuth callbacks in query or fragment', () {
    final app = Uri.parse('https://example.org/');
    expect(failedAuthRedirect(app.resolve('?error=access_denied')), isTrue);
    expect(
      failedAuthRedirect(app.resolve('#error_code=access_denied')),
      isTrue,
    );
    expect(failedAuthRedirect(app.resolve('?code=returned')), isFalse);
    expect(failedAuthRedirect(app.resolve('#/')), isFalse);
  });

  Future<bool> check(String body, {int status = 200}) => http.runWithClient(
    () => googleProviderEnabled(
      Uri.parse('https://project.supabase.co/'),
      'sb_publishable_test',
    ),
    () => MockClient((request) async {
      expect(
        request.url.toString(),
        'https://project.supabase.co/auth/v1/settings',
      );
      expect(request.headers['apikey'], 'sb_publishable_test');
      expect(request.headers.containsKey('Authorization'), isFalse);
      return http.Response(body, status);
    }),
  );

  test('Check live Google configuration on every attempt', () async {
    expect(await check('{"external":{"google":false,"email":true}}'), isFalse);
    expect(await check('{"external":{"google":true}}'), isTrue);
  });

  test('A settings error cannot start an OAuth redirect', () async {
    await expectLater(
      check('{"external":{"google":true}}', status: 401),
      throwsFormatException,
    );
    await expectLater(check('{"external":{}}'), throwsFormatException);
    await expectLater(check('invalid'), throwsFormatException);
  });
}
