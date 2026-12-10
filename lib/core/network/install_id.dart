import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// A random number for this installation, used only to count daily AI uses.
/// It says nothing about the person or the phone, and a reinstall changes it.
abstract final class InstallId {
  static const key = 'install_id';

  static String readOrCreate(SharedPreferencesWithCache preferences) {
    if (preferences.getString(key) case final saved?) return saved;
    final created = const Uuid().v4();
    unawaited(preferences.setString(key, created));
    return created;
  }
}
