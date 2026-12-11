/// An error whose message is already written for the user.
class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

/// Turns any error into one plain sentence the user can act on.
String friendlyError(Object e) {
  if (e is AppException) return e.message;
  final s = e.toString();
  final m = RegExp(r'message: ([^,}]+)').firstMatch(s) ?? RegExp(r'"error"\s*:\s*"([^"]+)"').firstMatch(s);
  var msg = m?.group(1)?.trim() ?? s.replaceFirst(RegExp(r'^\w*Exception:?\s*'), '');
  if (msg.contains('SocketException') || msg.contains('Failed host lookup') || msg.contains('ClientException')) {
    return 'No internet connection. Check your data and try again.';
  }
  if (msg.contains('Invalid login credentials')) return 'That email and password don\'t match.';
  if (msg.contains('Email not confirmed')) return 'Confirm your email first. We sent you a link.';
  if (msg.contains('PGRST') || msg.contains('schema cache')) {
    return 'The server isn\'t set up yet. Run the database migration in Supabase.';
  }
  if (msg.length > 160) msg = '${msg.substring(0, 157)}…';
  return msg.isEmpty ? 'Something went wrong. Try again.' : msg;
}
