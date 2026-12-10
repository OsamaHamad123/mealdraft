import 'dart:async';
import 'dart:convert';

typedef ServerEvent = ({String name, Map<String, dynamic> data});

/// Reads server-sent events from bytes that can be cut anywhere, even in the
/// middle of a letter.
///
/// It throws a [FormatException] when the data is not a JSON object.
Stream<ServerEvent> readServerEvents(Stream<List<int>> bytes) async* {
  var name = '';
  final data = StringBuffer();
  final lines = bytes.transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in lines) {
    if (line.startsWith('event:')) {
      name = line.substring(6).trim();
    } else if (line.startsWith('data:')) {
      data.write(line.substring(5).trim());
    } else if (line.isEmpty && data.isNotEmpty) {
      final json = jsonDecode(data.toString());
      if (json is! Map<String, dynamic>) {
        throw const FormatException('event data is not an object');
      }
      yield (name: name, data: json);
      name = '';
      data.clear();
    }
  }
}
