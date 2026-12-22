import 'dart:convert';

import 'package:http/http.dart' as http;

/// Keep the GitHub Pages subpath, without forwarding old codes or fragments.
Uri authRedirect(Uri page, {bool recovery = false}) => Uri.parse(
  '${page.origin}${page.path}',
).replace(queryParameters: recovery ? {'recovery': '1'} : null);

bool failedAuthRedirect(Uri page) {
  final fragment = Uri.splitQueryString(page.fragment);
  return ['error', 'error_code', 'error_description'].any(
    (key) => page.queryParameters.containsKey(key) || fragment.containsKey(key),
  );
}

/// An unconfigured provider otherwise redirects the browser to a JSON error.
/// Check at tap time so enabling Google in Supabase takes effect immediately.
Future<bool> googleProviderEnabled(Uri project, String publishableKey) async {
  final response = await http
      .get(
        project.resolve('/auth/v1/settings'),
        headers: {'apikey': publishableKey},
      )
      .timeout(const Duration(seconds: 8));
  if (response.statusCode == 200) {
    if (jsonDecode(response.body) case {'external': {'google': bool enabled}}) {
      return enabled;
    }
  }
  throw const FormatException('Could not check Google sign-in availability.');
}
