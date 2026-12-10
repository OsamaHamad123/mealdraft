import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// In a browser the database needs two files next to the app. They come from
/// the drift package, and other versions may not work together.
void main() {
  test('web/ has the files of the installed drift version', () {
    final config = jsonDecode(
      File('.dart_tool/package_config.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final drift = (config['packages'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((package) => package['name'] == 'drift');
    final root = Directory.fromUri(
      Directory.current.uri
          .resolve('.dart_tool/')
          .resolve(drift['rootUri'] as String),
    ).path;

    const files = {
      'drift_worker.js': 'drift_worker.js',
      'sqlite3.wasm': 'extension/devtools/build/sqlite3.wasm',
    };
    for (final MapEntry(key: ours, value: theirs) in files.entries) {
      expect(
        File('web/$ours').readAsBytesSync(),
        File('$root/$theirs').readAsBytesSync(),
        reason: 'Copy $theirs from the drift package to web/$ours',
      );
    }
  });
}
