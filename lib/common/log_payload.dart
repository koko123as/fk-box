// Follows `Formatter.FormatSimple` in sing-box's log/format.go, which writes a
// line as `[id duration] tag: message`; a line without a tag stays plain text.
final _contextPattern = RegExp(r'^\[\d+ [^\]]+\] (.+)$', dotAll: true);

final _tagPattern = RegExp(
  r'^((?:[\w-]+/)?[\w-]+(?:\[[^\]]*\])?): (.+)$',
  dotAll: true,
);

class LogPayload {
  final String tag;
  final String message;

  const LogPayload({this.tag = '', required this.message});

  factory LogPayload.parse(String payload) {
    final body = _contextPattern.firstMatch(payload)?[1] ?? payload;
    final tagged = _tagPattern.firstMatch(body);
    if (tagged == null) {
      return LogPayload(message: body);
    }
    return LogPayload(tag: tagged[1]!, message: tagged[2]!);
  }
}
