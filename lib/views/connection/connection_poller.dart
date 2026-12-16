import 'dart:typed_data';

import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reads the open connections into the log, after its last poll's samples.
void pollConnections(WidgetRef ref) {
  final open = ref.read(coreStatusProvider) == CoreStatus.connected
      ? ref.read(connectionBookProvider).read()
      : (trackers: const <TrackerInfo>[], details: Int64List(0));
  ref
      .read(requestsProvider.notifier)
      .poll(open.trackers, open.details, DateTime.now());
}
