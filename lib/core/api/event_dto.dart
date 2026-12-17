part of 'dto.dart';

@immutable
sealed class CoreEventDto {
  const CoreEventDto();

  factory CoreEventDto.fromJson(JsonMap json) => switch (json['type']) {
    'stateChanged' => StateChangedEvent.fromJson(json),
    'delay' => DelayEvent(
      DelayResult(
        name: json['name'] as String,
        url: json['url'] as String,
        value: json['value'] as int,
      ),
    ),
    _ => const UnknownCoreEvent(),
  };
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

  static CoreEventDto fromJson(JsonMap json) {
    final origin = ChangeOrigin.values.asNameMap()[json['origin']];
    final change = _map(json['change']);
    return StateChangedEvent(
      seq: json['seq'] as int,
      origin: origin ?? ChangeOrigin.controller,
      change: switch (change['type']) {
        'selected' => SelectedChange(
          group: change['group'] as String,
          proxy: change['proxy'] as String,
        ),
        'general' => GeneralStateDto.fromJson(change),
        'applied' => const AppliedChange(),
        _ => const UnknownStateChange(),
      },
    );
  }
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

  factory GeneralSettings.fromJson(JsonMap json) => GeneralSettings(
    mode: json['mode'] as String,
    logLevel: json['logLevel'] as String,
    mixedPort: json['mixedPort'] as int?,
  );
}

final class AppliedChange extends StateChange {
  const AppliedChange();
}

final class UnknownStateChange extends StateChange {
  const UnknownStateChange();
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

  factory GeneralStateDto.fromJson(JsonMap json) => GeneralStateDto(
    seq: json['seq'] as int,
    general: GeneralSettings.fromJson(json),
    selections: {
      for (final MapEntry(:key, :value) in _map(json['selections']).entries)
        key: value as String,
    },
    fellBack: json['fellBack'] as bool? ?? false,
  );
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
