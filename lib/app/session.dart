import 'package:flutter/foundation.dart';

/// Bumped whenever the signed-in user's profile changes (role chosen,
/// workshop set up, name edited), so [SessionGate] reloads it.
///
/// Lives in its own file so feature screens can call [refreshSession]
/// without importing the app shell.
final sessionVersion = ValueNotifier<int>(0);

void refreshSession() => sessionVersion.value++;
