import 'package:mew_box/core/api/dto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const settings = {
    'mode': 'global',
    'logLevel': 'info',
    'allowLan': true,
    'ipv6': false,
    'mixedPort': 7890,
    'tcpConcurrent': true,
    'findProcessMode': 'strict',
  };

  test('GeneralStateDto reads fellBack and defaults it to false', () {
    final normal = GeneralStateDto.fromJson({
      ...settings,
      'seq': 1,
      'selections': {'Proxy': 'HK'},
    });
    expect(normal.fellBack, isFalse);
    expect(normal.general.mixedPort, 7890);
    expect(normal.selections, {'Proxy': 'HK'});

    final fallback = GeneralStateDto.fromJson({
      ...settings,
      'seq': 2,
      'mixedPort': 0,
      'selections': <String, dynamic>{},
      'fellBack': true,
    });
    expect(fallback.fellBack, isTrue);
    expect(fallback.general.mixedPort, 0);
  });

  test('a general change reads as the general state beside its type', () {
    final event =
        CoreEventDto.fromJson({
              'type': 'stateChanged',
              'seq': 7,
              'origin': 'controller',
              'change': {
                ...settings,
                'type': 'general',
                'seq': 7,
                'selections': {'Proxy': 'HK'},
              },
            })
            as StateChangedEvent;
    final state = event.change as GeneralStateDto;
    expect((event.seq, event.origin), (7, ChangeOrigin.controller));
    expect((state.general.mode, state.general.allowLan), ('global', true));
    expect(state.fellBack, isFalse);
  });
}
