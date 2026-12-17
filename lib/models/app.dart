import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:flutter/services.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'common.dart';
import 'connection_log.dart';

part 'generated/app.freezed.dart';

typedef DelayMap = Map<String, Map<String, int?>>;

sealed class TunAuthorization {
  const TunAuthorization();
}

final class TunUnasked extends TunAuthorization {
  const TunUnasked();
}

final class TunAsking extends TunAuthorization {
  const TunAsking();
}

/// Not const: a grant is told apart from a later one by identity.
final class TunGrant extends TunAuthorization {
  TunGrant();
}

final class TunDisabled extends TunAuthorization {
  const TunDisabled();
}

@Freezed(toStringOverride: false)
abstract class AppState with _$AppState {
  const factory AppState({
    @Default(false) bool isInit,
    @Default(PageLabel.dashboard) PageLabel pageLabel,
    @Default([]) List<Package> packages,
    @Default(0) int sortNum,
    required Size viewSize,
    @Default(0) double sideWidth,
    @Default({}) DelayMap delayMap,
    @Default([]) List<Group> groups,
    required Brightness brightness,
    int? runTime,
    String? localIp,
    required ConnectionLog requests,
    required int version,
    required FixedList<Log> logs,
    required FixedList<Traffic> traffics,
    required Traffic totalTraffic,
    @Default(false) bool loading,
    required SystemUiOverlayStyle systemUiOverlayStyle,
    @Default(CoreStatus.connecting) CoreStatus coreStatus,
  }) = _AppState;
}

extension AppStateExt on AppState {
  ViewMode get viewMode => getViewMode(viewSize.width);

  bool get isStart => runTime != null;
}
