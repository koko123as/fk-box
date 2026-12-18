import 'package:mew_box/common/app_localizations.dart';

import 'api/dto.dart';
import 'singbox/config.dart';

extension SingBoxAdditionL10n on SingBoxAddition {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      SingBoxAddition.outbounds => appLocalizations.extendOutbounds,
      SingBoxAddition.endpoints => appLocalizations.extendEndpoints,
      SingBoxAddition.routeRules => appLocalizations.extendRouteRules,
      SingBoxAddition.ruleSets => appLocalizations.ruleSets,
      SingBoxAddition.dnsServers => appLocalizations.extendDnsServers,
      SingBoxAddition.dnsRules => appLocalizations.extendDnsRules,
    };
  }
}

extension ServiceFaultL10n on ServiceFault {
  String get serviceLabel {
    final appLocalizations = currentAppLocalizations;
    final kind = switch (service) {
      FaultService.mixed => appLocalizations.mixedPort,
      FaultService.http => appLocalizations.httpPort,
      FaultService.socks => appLocalizations.socksPort,
      FaultService.redir => appLocalizations.redirPort,
      FaultService.tproxy => appLocalizations.tproxyPort,
      FaultService.tun => appLocalizations.tun,
      FaultService.dns => appLocalizations.dnsServer,
      FaultService.mesh => appLocalizations.tailscale,
      FaultService.listener => appLocalizations.inbound,
      FaultService.unknown => appLocalizations.other,
    };
    return [kind, name, address].where((part) => part.isNotEmpty).join(' ');
  }

  String get reasonLabel {
    final appLocalizations = currentAppLocalizations;
    return switch (reason) {
      FaultReason.addressInUse => appLocalizations.faultAddressInUse,
      FaultReason.addressNotAvailable =>
        appLocalizations.faultAddressNotAvailable,
      FaultReason.permissionDenied => appLocalizations.faultPermissionDenied,
      FaultReason.other => message,
    };
  }
}
