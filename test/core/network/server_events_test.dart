import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mealdraft/core/network/server_events.dart';

void main() {
  Stream<List<int>> cut(String text, int size) async* {
    final bytes = utf8.encode(text);
    for (var i = 0; i < bytes.length; i += size) {
      yield bytes.sublist(i, i + size > bytes.length ? bytes.length : i + size);
    }
  }

  const stream =
      'event: delta\ndata: {"text":"Crème – "}\n\n'
      ': a comment\n\n'
      'event: done\r\ndata: {"chatsLeft":3}\r\n\r\n';

  for (final size in [1, 7, 1000]) {
    test('reads events that arrive in pieces of $size bytes', () async {
      final events = await readServerEvents(cut(stream, size)).toList();
      expect(events.map((event) => event.name), ['delta', 'done']);
      expect(events.first.data, {'text': 'Crème – '});
      expect(events.last.data, {'chatsLeft': 3});
    });
  }

  test('half an event at the end is dropped', () async {
    final events = readServerEvents(cut('event: delta\ndata: {"text":"x', 5));
    expect(await events.toList(), isEmpty);
  });

  test('something that is not our format is an error', () {
    for (final data in ['<html>', '[1]']) {
      expect(
        readServerEvents(cut('data: $data\n\n', 9)).toList(),
        throwsFormatException,
      );
    }
  });
}
