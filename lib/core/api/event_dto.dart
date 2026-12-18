part of 'dto.dart';

@immutable
sealed class CoreEventDto {
  const CoreEventDto();
}

enum ChangeOrigin { host, controller, core }

final class StateChangedEvent extends CoreEventDto {
  final int seq;
  final ChangeOrigin origin;
  final StateChange change;

  const StateChangedEvent({
    required this.seq,
    required this.origin,
    required this.change,
  });
}

@immutable
sealed class StateChange {
  const StateChange();
}

final class SelectedChange extends StateChange {
  final String group;
  final String proxy;

  const SelectedChange({required this.group, required this.proxy});
}

/// Only the settings a dashboard can change; the rest are the host's own.
@immutable
class GeneralSettings {
  final String mode;
  final String logLevel;

  /// The mixed inbound the profile itself declares; null when only the app's
  /// own one, or none, takes proxy clients.
  final int? mixedPort;

  const GeneralSettings({
    required this.mode,
    required this.logLevel,
    this.mixedPort,
  });
}

/// The answer of `config.general`, which a general change carries too.
final class GeneralStateDto extends StateChange {
  final int seq;
  final GeneralSettings general;
  final Map<String, String> selections;
  final bool fellBack;

  const GeneralStateDto({
    required this.seq,
    required this.general,
    required this.selections,
    this.fellBack = false,
  });
}

final class DelayEvent extends CoreEventDto {
  final DelayResult result;

  const DelayEvent(this.result);
}

final class UnknownCoreEvent extends CoreEventDto {
  const UnknownCoreEvent();
}

/// Marks a gap in `events.watch`: events were lost and state derived from them
/// must be read again.
final class EventsResynced extends CoreEventDto {
  const EventsResynced();
}
