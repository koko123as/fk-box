import 'package:flutter/foundation.dart';

enum ConfigWarningLevel { info, warning }

typedef ConfigWarningSubject = ({String kind, String name});

@immutable
class ConfigWarning {
  const ConfigWarning({
    required this.level,
    required this.path,
    required this.message,
    this.code,
    this.key,
    this.subject,
  });

  factory ConfigWarning.fromJson(Map<String, dynamic> json) {
    return ConfigWarning(
      level: json['level'] == 'warning'
          ? ConfigWarningLevel.warning
          : ConfigWarningLevel.info,
      path: json['path'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }

  final ConfigWarningLevel level;
  final String path;
  final String message;
  final String? code;
  final String? key;
  final ConfigWarningSubject? subject;

  String get statement {
    final name = subject?.name;
    return name != null && message.startsWith('$name: ')
        ? message.substring(name.length + 2)
        : message;
  }

  @override
  bool operator ==(Object other) =>
      other is ConfigWarning &&
      other.level == level &&
      other.path == path &&
      other.message == message &&
      other.code == code &&
      other.key == key &&
      other.subject == subject;

  @override
  int get hashCode => Object.hash(level, path, message, code, key, subject);
}

extension ConfigWarningsExt on Iterable<ConfigWarning> {
  List<ConfigWarning> get warnings => [
    for (final item in this)
      if (item.level == ConfigWarningLevel.warning) item,
  ];

  List<List<ConfigWarning>> get grouped {
    final groups = <Object, List<ConfigWarning>>{};
    for (final item in this) {
      final shared = item.key != null || item.subject != null;
      final id = shared ? (item.code, item.key, item.statement) : Object();
      (groups[id] ??= []).add(item);
    }
    return [...groups.values];
  }
}
