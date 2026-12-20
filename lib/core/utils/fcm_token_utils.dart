/// Helpers for the optional `users.fcmTokens` array.
/// Missing or empty lists mean the user has not registered a device.
abstract final class FcmTokenUtils {
  static const int maxTokens = 8;

  static List<String> parse(Object? raw) {
    if (raw is! List) return const <String>[];
    final List<String> tokens = <String>[];
    for (final Object? value in raw) {
      if (value is! String) continue;
      final String token = value.trim();
      if (token.isEmpty || tokens.contains(token)) continue;
      tokens.add(token);
    }
    if (tokens.length <= maxTokens) return tokens;
    return tokens.sublist(tokens.length - maxTokens);
  }

  static List<String> add(List<String> current, String token) {
    final String next = token.trim();
    if (next.isEmpty) return parse(current);
    final List<String> tokens = parse(current)..remove(next);
    tokens.add(next);
    if (tokens.length <= maxTokens) return tokens;
    return tokens.sublist(tokens.length - maxTokens);
  }

  static List<String> remove(List<String> current, String token) {
    final String target = token.trim();
    return parse(current).where((String value) => value != target).toList();
  }
}
