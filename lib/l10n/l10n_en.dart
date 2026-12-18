// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get rule => 'Rule';

  @override
  String get rules => 'Rules';

  @override
  String get global => 'Global';

  @override
  String get direct => 'Direct';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get proxies => 'Proxies';

  @override
  String get profile => 'Profile';

  @override
  String get profiles => 'Profiles';

  @override
  String get tools => 'Tools';

  @override
  String get logs => 'Logs';

  @override
  String get resources => 'Resources';

  @override
  String get usageDay => 'Day';

  @override
  String get usageWeek => 'Week';

  @override
  String get usageMonth => 'Month';

  @override
  String get usageToday => 'Today';

  @override
  String get usageYesterday => 'Yesterday';

  @override
  String get usageThisWeek => 'This week';

  @override
  String get usageLastWeek => 'Last week';

  @override
  String get usageThisMonth => 'This month';

  @override
  String get usageLastMonth => 'Last month';

  @override
  String get usagePrevious => 'Previous';

  @override
  String get usageNext => 'Next';

  @override
  String get usageProxy => 'Proxy';

  @override
  String get usageApps => 'Apps';

  @override
  String get usageDomains => 'Domains';

  @override
  String get usageNodes => 'Nodes';

  @override
  String usageAllDay(Object period) {
    return '$period, all day';
  }

  @override
  String usageProxyShare(Object percent) {
    return '$percent% proxied';
  }

  @override
  String usageLargestShown(Object count) {
    return 'Only the largest $count are shown';
  }

  @override
  String get usageAllApps => 'All apps';

  @override
  String get usageAllDomains => 'All domains';

  @override
  String get usageAllNodes => 'All nodes';

  @override
  String get usageAppDetail => 'App details';

  @override
  String get usageDomainDetail => 'Domain details';

  @override
  String get usageNodeDetail => 'Node details';

  @override
  String get usageHosts => 'Hostnames';

  @override
  String usageShare(Object percent) {
    return '$percent% of total';
  }

  @override
  String get usageOff => 'Traffic statistics are off';

  @override
  String get usageOffNotice => 'New traffic isn\'t recorded';

  @override
  String get usageOffDesc =>
      'Turn on to record usage by app, domain and node. The data stays on this device.';

  @override
  String get usageNotRecording => 'Not recording';

  @override
  String get usageNoTraffic => 'No traffic yet';

  @override
  String get usageTodayNarrow => 'Now';

  @override
  String get trafficUsage => 'Traffic usage';

  @override
  String get networkSpeed => 'Network speed';

  @override
  String get outboundMode => 'Outbound mode';

  @override
  String get noProfileDirect => 'No profile, all traffic goes direct';

  @override
  String get serviceStatus => 'Service status';

  @override
  String get serviceRestricted => 'Access restricted';

  @override
  String get serviceAvailable => 'Available';

  @override
  String get serviceUnavailable => 'Unavailable';

  @override
  String get serviceFailed => 'Check failed';

  @override
  String get serviceDisallowedIsp => 'Disallowed ISP';

  @override
  String get serviceBlocked => 'Blocked';

  @override
  String get serviceUnsupportedRegion => 'Region not supported';

  @override
  String get serviceOriginalsOnly => 'Originals only';

  @override
  String get serviceComingSoon => 'Coming soon';

  @override
  String get servicePending => 'Not checked';

  @override
  String get serviceManage => 'Manage services';

  @override
  String get serviceCheckAll => 'Check all';

  @override
  String get upload => 'Upload';

  @override
  String get download => 'Download';

  @override
  String get usedTraffic => 'Used traffic';

  @override
  String get totalTraffic => 'Total traffic';

  @override
  String get expireTime => 'Expiration time';

  @override
  String get nullProfileDesc => 'Add a profile to get started';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get defaultText => 'Default';

  @override
  String get more => 'More';

  @override
  String get other => 'Other';

  @override
  String get about => 'About';

  @override
  String get en => 'English';

  @override
  String get es => 'Spanish';

  @override
  String get fr => 'French';

  @override
  String get ja => 'Japanese';

  @override
  String get ko => 'Korean';

  @override
  String get ru => 'Russian';

  @override
  String get zhCN => 'Simplified Chinese';

  @override
  String get theme => 'Theme';

  @override
  String get runtimeConfig => 'Runtime config';

  @override
  String get tun => 'TUN';

  @override
  String get tailscale => 'Tailscale';

  @override
  String get tunDesc => 'TUN works only in administrator mode.';

  @override
  String get minimizeOnExit => 'Minimize on exit';

  @override
  String get autoLaunch => 'Auto launch';

  @override
  String get silentLaunch => 'Silent launch';

  @override
  String get autoRun => 'Auto run';

  @override
  String get autoRunDesc => 'Auto run starts the proxy when the app opens.';

  @override
  String get logcat => 'Logcat';

  @override
  String get logcatDesc => 'Turning off Logcat hides the logs entry.';

  @override
  String get autoCheckUpdate => 'Auto check for updates';

  @override
  String get updateChannel => 'Update channel';

  @override
  String get updateChannelStable => 'Stable';

  @override
  String get updateChannelPre => 'Prerelease';

  @override
  String get checkCertificate => 'Verify TLS certificates';

  @override
  String get checkCertificateDesc =>
      'With TLS verification off, subscriptions and backups are open to man-in-the-middle attacks.';

  @override
  String get accessControl => 'Access control';

  @override
  String get edit => 'Edit';

  @override
  String get confirm => 'Confirm';

  @override
  String get update => 'Update';

  @override
  String get add => 'Add';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get qrcode => 'QR code';

  @override
  String get qrcodeDesc => 'Scan a QR code to obtain a profile';

  @override
  String get url => 'URL';

  @override
  String get link => 'Link';

  @override
  String get file => 'File';

  @override
  String get name => 'Name';

  @override
  String get profileNameNullValidationDesc => 'Please enter the profile name';

  @override
  String get profileUrlNullValidationDesc => 'Please enter the profile URL';

  @override
  String get profileUrlInvalidValidationDesc =>
      'Please enter a valid profile URL';

  @override
  String get autoUpdate => 'Auto update';

  @override
  String get autoUpdateInterval => 'Auto-update interval';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc =>
      'Please enter the auto-update interval';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc =>
      'Please enter a valid interval';

  @override
  String get themeMode => 'Theme mode';

  @override
  String get themeColor => 'Theme color';

  @override
  String get preview => 'Preview';

  @override
  String get auto => 'Auto';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get importFromLink => 'Import from link';

  @override
  String get sendFromPhone => 'Send from phone';

  @override
  String get sendFromPhoneTip =>
      'Scan the code with your phone\'s camera and paste the link on the page that opens. Both devices need to be on the same network.';

  @override
  String get sendFromPhoneNoNetwork =>
      'This device is not connected to a local network';

  @override
  String get sendFromPhonePermissionDenied =>
      'Receiving a link from your phone needs the Nearby devices permission, which lets MewBox reach the local network. Turn it on in the app\'s settings.';

  @override
  String get sendFromPhonePageTitle => 'Send a link to MewBox';

  @override
  String get sendFromPhonePageHint => 'Subscription link';

  @override
  String get send => 'Send';

  @override
  String get sendFromPhonePageSent =>
      'Sent. Confirm the import on the other device.';

  @override
  String get sendFromPhoneConfirmTitle => 'Import the link from your phone?';

  @override
  String get shareQrcodeTip =>
      'Scan with MewBox on another device to import this profile.';

  @override
  String get qrcodeTooLongTip =>
      'This link is too long for a QR code. Use Copy link instead.';

  @override
  String get submit => 'Submit';

  @override
  String createProfileFromUrlTip(Object url) {
    return 'Do you want to create a profile from $url?';
  }

  @override
  String get create => 'Create';

  @override
  String get pleaseUploadValidQrcode => 'Please upload a valid QR code';

  @override
  String get blacklistMode => 'Blacklist mode';

  @override
  String get whitelistMode => 'Whitelist mode';

  @override
  String get selectAll => 'Select all';

  @override
  String get cancelSelectAll => 'Deselect all';

  @override
  String get appAccessControl => 'App access control';

  @override
  String get accessControlAllowDesc => 'Only selected apps go through the VPN';

  @override
  String get accessControlNotAllowDesc =>
      'Selected apps are excluded from the VPN';

  @override
  String get accessControlDisabledDesc => 'App access control is disabled';

  @override
  String accessControlSelectedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
    );
    return '$_temp0';
  }

  @override
  String get port => 'Port';

  @override
  String get logLevel => 'Log level';

  @override
  String get show => 'Show';

  @override
  String get exit => 'Exit';

  @override
  String get systemProxy => 'System proxy';

  @override
  String get safeMode => 'Safe mode';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName (Safe mode)';
  }

  @override
  String get project => 'Project';

  @override
  String get core => 'Core';

  @override
  String get ui => 'UI';

  @override
  String get tabAnimation => 'Tab animation';

  @override
  String get desc =>
      'A multi-platform proxy client based on the sing-box core, simple and easy to use, open-source and ad-free.';

  @override
  String get startVpn => 'Starting VPN…';

  @override
  String get stopVpn => 'Stopping VPN…';

  @override
  String get compatible => 'Compatibility mode';

  @override
  String get notSelectedTip => 'The current proxy group cannot be selected';

  @override
  String get changeProxyFailedTip =>
      'Failed to switch proxy; the previous selection has been restored';

  @override
  String get databaseWriteFailedTip =>
      'Failed to save the change; it has been rolled back';

  @override
  String get tip => 'Tip';

  @override
  String get account => 'Account';

  @override
  String get backup => 'Backup';

  @override
  String get backupSuccess => 'Backup successful';

  @override
  String get noInfo => 'No info';

  @override
  String get pleaseBindWebDAV => 'Please bind WebDAV';

  @override
  String get bind => 'Bind';

  @override
  String get connectivity => 'Connectivity: ';

  @override
  String get webDAVConfiguration => 'WebDAV configuration';

  @override
  String get address => 'Address';

  @override
  String get addressTip => 'Please enter a valid WebDAV address';

  @override
  String get password => 'Password';

  @override
  String get checkUpdate => 'Check for updates';

  @override
  String get discoverNewVersion => 'New version found';

  @override
  String get checkUpdateError => 'The app is already up to date';

  @override
  String get goDownload => 'Download';

  @override
  String get unknown => 'Unknown';

  @override
  String get country => 'Region';

  @override
  String get search => 'Search';

  @override
  String get app => 'App';

  @override
  String get general => 'General';

  @override
  String get startupAndBackground => 'Startup and background';

  @override
  String get logsAndDiagnostics => 'Logs and diagnostics';

  @override
  String get userAgent => 'User-Agent';

  @override
  String get requests => 'Requests';

  @override
  String get captureOverview => 'Capture overview';

  @override
  String get captureLive => 'Live now';

  @override
  String get captureFailures => 'Dial failures';

  @override
  String get captureRetained => 'In the log';

  @override
  String get captureThroughput => 'Throughput';

  @override
  String get captureQuality => 'Routing & quality';

  @override
  String captureRecent(Object count) {
    return 'Last $count connections';
  }

  @override
  String get captureHosts => 'Top hosts';

  @override
  String get captureCount => 'Count';

  @override
  String get captureByCount => 'By count';

  @override
  String get captureByTraffic => 'By traffic';

  @override
  String get captureBlocked => 'Blocked';

  @override
  String get captureMixed => 'Multiple';

  @override
  String get recentRequests => 'Recent requests';

  @override
  String get init => 'Init';

  @override
  String get infiniteTime => 'Never expires';

  @override
  String get connections => 'Connections';

  @override
  String get liveConnections => 'Live connections';

  @override
  String get speed => 'Speed';

  @override
  String get closeActiveConnections => 'Close all active connections';

  @override
  String closeActiveConnectionsTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active connections will close.',
      one: '1 active connection will close.',
    );
    return '$_temp0 Apps using them reconnect on their own, though downloads and calls in progress may drop.';
  }

  @override
  String get connectionsAll => 'All';

  @override
  String get connectionsActive => 'Active';

  @override
  String get connectionsFailed => 'Failed';

  @override
  String get connectionRuleGlobal => 'Global mode';

  @override
  String get connectionRuleNone => 'No rule';

  @override
  String get failureRefused => 'Refused';

  @override
  String get failureUnreachable => 'Unreachable';

  @override
  String get failureDns => 'DNS failed';

  @override
  String get failureHandshake => 'Handshake failed';

  @override
  String get failureOther => 'Other error';

  @override
  String get connectionClosed => 'Closed';

  @override
  String get timeline => 'Timeline';

  @override
  String get connectionInfo => 'Info';

  @override
  String connectionRuleIndex(Object number) {
    return '#$number';
  }

  @override
  String get handshake => 'Handshake';

  @override
  String get now => 'Now';

  @override
  String get connectionEndLocal => 'Closed locally';

  @override
  String get connectionEndRemote => 'Closed by the remote';

  @override
  String get connectionEndFinished => 'Finished';

  @override
  String get connectionEndReset => 'Reset';

  @override
  String get connectionEndCore => 'Closed by the Core';

  @override
  String get fakeIpMapping => 'fake-ip mapping';

  @override
  String get dnsFromHosts => 'From hosts';

  @override
  String get condition => 'Condition';

  @override
  String get addCondition => 'Add condition';

  @override
  String get conditionField => 'Field';

  @override
  String get conditionContains => 'Contains';

  @override
  String get conditionEquals => 'Equals';

  @override
  String get conditionTip =>
      'Conditions on one field match any of them, on different fields all. Search takes the same form, as in host:github.com -app:chrome.';

  @override
  String get conditionNotContains => 'Excludes';

  @override
  String get conditionNotEquals => 'Not equal';

  @override
  String get editCondition => 'Edit condition';

  @override
  String conditionValuesIn(String field) {
    return '$field in the list';
  }

  @override
  String conditionShows(String count) {
    return 'Connections shown: $count';
  }

  @override
  String get conditionRows => 'Any in a row, every row';

  @override
  String get clearAll => 'Clear all';

  @override
  String get conditionOr => 'or';

  @override
  String get connectionPath => 'Path';

  @override
  String get processPath => 'Process path';

  @override
  String get proxyNode => 'Node';

  @override
  String get closingTime => 'Closed at';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => 'Only this app';

  @override
  String get hideThisHost => 'Hide this host';

  @override
  String get copySummary => 'Copy summary';

  @override
  String get inbound => 'Inbound';

  @override
  String get intranetIP => 'Intranet IP';

  @override
  String get allowLan => 'Allow LAN';

  @override
  String get view => 'View';

  @override
  String get cut => 'Cut';

  @override
  String get copy => 'Copy';

  @override
  String get clipboardWriteFailed =>
      'Couldn\'t copy to the clipboard. The selection may be too large';

  @override
  String get paste => 'Paste';

  @override
  String get testUrl => 'Test URL';

  @override
  String get delayTestTimeout => 'Delay test timeout';

  @override
  String get sync => 'Sync';

  @override
  String get exclude => 'Hide from recent tasks';

  @override
  String get compact => 'Compact';

  @override
  String get tab => 'Tab';

  @override
  String get list => 'List';

  @override
  String get delay => 'Delay';

  @override
  String get style => 'Style';

  @override
  String get size => 'Size';

  @override
  String get sort => 'Sort';

  @override
  String get columns => 'Columns';

  @override
  String get proxyGroup => 'Proxy group';

  @override
  String get go => 'Go';

  @override
  String get externalLink => 'External link';

  @override
  String get autoCloseConnections => 'Auto close connections';

  @override
  String get showNotificationStopAction => 'Stop button in notification';

  @override
  String get pureBlackMode => 'Pure black mode';

  @override
  String get sidebar => 'Sidebar';

  @override
  String get backgroundBlur => 'Background blur';

  @override
  String get listIcons => 'List icons';

  @override
  String get filledIcons => 'Filled icons';

  @override
  String get entries => ' entries';

  @override
  String get local => 'Local';

  @override
  String get remote => 'Remote';

  @override
  String get mode => 'Mode';

  @override
  String get time => 'Time';

  @override
  String get source => 'Source';

  @override
  String get action => 'Action';

  @override
  String get intelligentSelected => 'Smart selection';

  @override
  String get clipboardImport => 'Import from clipboard';

  @override
  String get clipboardNoPackageNames =>
      'No package names found in the clipboard';

  @override
  String get clipboardExport => 'Export to clipboard';

  @override
  String get layout => 'Layout';

  @override
  String get tight => 'Tight';

  @override
  String get standard => 'Standard';

  @override
  String get loose => 'Loose';

  @override
  String get profilesSort => 'Sort profiles';

  @override
  String get start => 'Start';

  @override
  String get runTime => 'Run time';

  @override
  String get stop => 'Stop';

  @override
  String get key => 'Key';

  @override
  String get value => 'Value';

  @override
  String get options => 'Options';

  @override
  String get enabled => 'Enabled';

  @override
  String get disabled => 'Disabled';

  @override
  String get loopback => 'UWP loopback exemption';

  @override
  String get ruleSets => 'Rule sets';

  @override
  String get subscriptionInfo => 'Subscription info';

  @override
  String get discardChanges => 'Discard the changes?';

  @override
  String get quickEdit => 'Quick edit';

  @override
  String get status => 'Status';

  @override
  String get dnsMode => 'DNS mode';

  @override
  String get domain => 'Domain';

  @override
  String get reset => 'Reset';

  @override
  String get actionView => 'Show/Hide';

  @override
  String get actionStart => 'Start/Stop';

  @override
  String get actionMode => 'Switch mode';

  @override
  String get actionProxy => 'System proxy';

  @override
  String get actionTun => 'TUN';

  @override
  String get actionRuleMode => 'Rule mode';

  @override
  String get actionGlobalMode => 'Global mode';

  @override
  String get actionDirectMode => 'Direct mode';

  @override
  String get actionDelayTest => 'Test all delays';

  @override
  String get actionUpdateProfiles => 'Update profiles';

  @override
  String get hotkeyManagement => 'Hotkey management';

  @override
  String get hotkeyDesc =>
      'Global hotkeys work even while the window is hidden. Tap an action to record its key combination.';

  @override
  String get hotkeyNotSet => 'Not set';

  @override
  String get pressKeyboard => 'Press a key combination';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return 'Include at least one of $modifiers';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return 'Already used by “$action”. Saving moves it here.';
  }

  @override
  String get hotkeyUnavailable =>
      'Not registered, it may be taken by another app';

  @override
  String get remove => 'Remove';

  @override
  String get noNetwork => 'No network';

  @override
  String get exportLogs => 'Export logs';

  @override
  String get exportSuccess => 'Export successful';

  @override
  String get iconStyle => 'Icon style';

  @override
  String get iconStyleFilled => 'Filled';

  @override
  String get iconStylePlain => 'Plain';

  @override
  String get iconStyleHidden => 'Hidden';

  @override
  String get filter => 'Filter';

  @override
  String get hideTimeoutProxies => 'Hide timed-out proxies';

  @override
  String get network => 'Network';

  @override
  String get bypassDomain => 'Bypass domains';

  @override
  String get pacMode => 'PAC mode';

  @override
  String get pacScript => 'PAC script';

  @override
  String get bypassLocalWindowsOnly => 'Windows only: host names without a dot';

  @override
  String get resetTip => 'Are you sure you want to reset?';

  @override
  String get icon => 'Icon';

  @override
  String get noData => 'No data';

  @override
  String get fontFamily => 'Font family';

  @override
  String get installedFonts => 'Installed fonts';

  @override
  String get toggle => 'Toggle';

  @override
  String get system => 'System';

  @override
  String get copyEnvVar => 'Copy environment variables';

  @override
  String get memoryCardSettings => 'Memory card settings';

  @override
  String get memoryDistribution => 'Breakdown';

  @override
  String get memoryTrend => 'Trend';

  @override
  String secondsAgoShort(Object count) {
    return '${count}s ago';
  }

  @override
  String get memoryInfo => 'Memory info';

  @override
  String get total => 'Total';

  @override
  String get memoryCoreNotRunning => 'Core is not running';

  @override
  String get memoryStale => 'Update failed. Showing the last reading.';

  @override
  String get memoryEstimateDesc =>
      'Estimated from process resident memory; it may differ from what the system reports.';

  @override
  String get dialog => 'Dialog';

  @override
  String get cancel => 'Cancel';

  @override
  String get fileIsUpdate => 'The file has been modified. Save the changes?';

  @override
  String get profileHasUpdate =>
      'The profile has been modified. Turn off auto update?';

  @override
  String get hasCacheChange => 'Cache the changes?';

  @override
  String get copySuccess => 'Copied successfully';

  @override
  String get copyLink => 'Copy link';

  @override
  String get exportFile => 'Export file';

  @override
  String get cacheCorrupt => 'The cache is corrupted. Clear it?';

  @override
  String get detectionTip => 'Relies on a third-party API; for reference only';

  @override
  String get listen => 'Listen';

  @override
  String get undo => 'Undo';

  @override
  String get redo => 'Redo';

  @override
  String get lineWrap => 'Word wrap';

  @override
  String get none => 'None';

  @override
  String get advancedConfig => 'Advanced configuration';

  @override
  String get content => 'Content';

  @override
  String get saveChanges => 'Save the changes?';

  @override
  String get applied => 'Applied';

  @override
  String get navigationBarStyle => 'Bottom bar';

  @override
  String get floating => 'Floating';

  @override
  String get docked => 'Docked';

  @override
  String get slide => 'Slide';

  @override
  String get fade => 'Fade';

  @override
  String get pureBlack => 'Pure black';

  @override
  String get customColor => 'Custom color';

  @override
  String get colorStyle => 'Color style';

  @override
  String get grid => 'Grid';

  @override
  String get spectrum => 'Spectrum';

  @override
  String get sliders => 'Sliders';

  @override
  String get hue => 'Hue';

  @override
  String get saturation => 'Saturation';

  @override
  String get brightness => 'Brightness';

  @override
  String get hex => 'Hex';

  @override
  String get monochromeScheme => 'Monochrome';

  @override
  String get vividStyle => 'Vivid';

  @override
  String get tintedStyle => 'Tinted';

  @override
  String get softStyle => 'Soft';

  @override
  String get developerMode => 'Developer mode';

  @override
  String get developerModeEnableTip => 'Developer mode is enabled.';

  @override
  String get messageTest => 'Message test';

  @override
  String get messageTestTip => 'This is a message.';

  @override
  String get crashDetected => 'Crash detected';

  @override
  String crashDetectedTip(Object name) {
    return 'The app failed to finish launching twice in a row. To break the loop, the profile $name has been deselected and automatic setup was skipped. You can select it again at any time.';
  }

  @override
  String get launchInterrupted => 'Launch did not finish';

  @override
  String get launchInterruptedTip =>
      'The app exited unexpectedly while it was starting up last time. Automatic setup was skipped for this launch; you can start it manually to retry.';

  @override
  String get clearData => 'Clear data';

  @override
  String get textScale => 'Text scaling';

  @override
  String get textScalePreview => 'Text in the app will look like this';

  @override
  String get followSystem => 'Follow system';

  @override
  String get internet => 'Internet';

  @override
  String get systemApp => 'System apps';

  @override
  String get noNetworkApp => 'No-network apps';

  @override
  String get restoreStrategy => 'Restore strategy';

  @override
  String get restoreStrategyOverride => 'Override';

  @override
  String get restoreStrategyCompatible => 'Compatible';

  @override
  String get logsTest => 'Logs test';

  @override
  String emptyTip(Object label) {
    return '$label cannot be empty';
  }

  @override
  String urlTip(Object label) {
    return '$label must be a URL';
  }

  @override
  String get invalidLinkTip => 'Not a subscription link';

  @override
  String numberTip(Object label) {
    return '$label must be a number';
  }

  @override
  String get interval => 'Interval';

  @override
  String existsTip(Object label) {
    return '$label already exists';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '$label must be at most $max characters';
  }

  @override
  String get singleImport => 'Single import';

  @override
  String get batchImport => 'Batch import';

  @override
  String get batchUrlInputTip => 'One URL per line';

  @override
  String get batchLinkInputTip => 'One link per line';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return '$count to add, $skipped skipped as existing';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return 'Line $line: $message';
  }

  @override
  String singleValueTip(Object label) {
    return '$label must be a single item';
  }

  @override
  String deleteTip(Object label) {
    return 'Are you sure you want to delete this $label?';
  }

  @override
  String deleteMultipTip(Object label) {
    return 'Are you sure you want to delete the selected $label?';
  }

  @override
  String nullTip(Object label) {
    return 'No $label yet';
  }

  @override
  String get script => 'Script';

  @override
  String get color => 'Color';

  @override
  String get unnamed => 'Unnamed';

  @override
  String get pleaseEnterScriptName => 'Please enter a script name';

  @override
  String get mixedPort => 'Mixed port';

  @override
  String get socksPort => 'SOCKS port';

  @override
  String get redirPort => 'Redir port';

  @override
  String get tproxyPort => 'TProxy port';

  @override
  String portTip(Object label) {
    return '$label must be between 1024 and 49151';
  }

  @override
  String get import => 'Import';

  @override
  String get importFile => 'Import from file';

  @override
  String get importUrl => 'Import from URL';

  @override
  String get startFromScratch => 'Start from scratch';

  @override
  String details(Object label) {
    return '$label details';
  }

  @override
  String get creationTime => 'Creation time';

  @override
  String get process => 'Process';

  @override
  String get host => 'Host';

  @override
  String get destination => 'Destination';

  @override
  String get destinationGeoIP => 'Destination GeoIP';

  @override
  String get destinationIPASN => 'Destination IP ASN';

  @override
  String get specialProxy => 'Special proxy';

  @override
  String get specialRules => 'Special rules';

  @override
  String get remoteDestination => 'Remote destination';

  @override
  String get networkType => 'Network type';

  @override
  String get log => 'Log';

  @override
  String get connection => 'Connection';

  @override
  String get request => 'Request';

  @override
  String get connected => 'Connected';

  @override
  String get disconnected => 'Disconnected';

  @override
  String get connecting => 'Connecting…';

  @override
  String get coreStatus => 'Core status';

  @override
  String get extendScript => 'Extend script';

  @override
  String get extendScriptDesc =>
      'Runs after the JSON override: main(config) receives the sing-box config as an object and returns the object that replaces it.';

  @override
  String get confirmClearAllData => 'Are you sure you want to clear all data?';

  @override
  String get loading => 'Loading…';

  @override
  String yearsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years ago',
      one: '1 year ago',
    );
    return '$_temp0';
  }

  @override
  String monthsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months ago',
      one: '1 month ago',
    );
    return '$_temp0';
  }

  @override
  String weeksAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks ago',
      one: '1 week ago',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Just now';

  @override
  String yearsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${count}y ago',
    );
    return '$_temp0';
  }

  @override
  String monthsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${count}mo ago',
    );
    return '$_temp0';
  }

  @override
  String daysAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${count}d ago',
    );
    return '$_temp0';
  }

  @override
  String hoursAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${count}h ago',
    );
    return '$_temp0';
  }

  @override
  String minutesAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${count}m ago',
    );
    return '$_temp0';
  }

  @override
  String get noLongerRemind => 'Don\'t remind me again';

  @override
  String get turnOn => 'Turn on';

  @override
  String get turnOff => 'Turn off';

  @override
  String get vpnConfigChangeDetected => 'VPN settings changed. Tap to restart';

  @override
  String get restart => 'Restart';

  @override
  String get speedStatistics => 'Speed statistics';

  @override
  String get resetPageChangesTip =>
      'This page has changes. Are you sure you want to reset?';

  @override
  String get customResources => 'Custom';

  @override
  String get unknownNetworkError => 'Unknown network error';

  @override
  String get backupFromNewerVersion =>
      'This backup comes from a newer version of the app. Update the app before restoring it';

  @override
  String get networkTimeoutError =>
      'The request timed out. Check your network or proxy, then try again';

  @override
  String get networkHostLookupError =>
      'Couldn\'t resolve the server address. Check that the URL is correct and DNS is working';

  @override
  String get monochromeIcon => 'Monochrome icon';

  @override
  String get networkConnectionError =>
      'Couldn\'t connect to the server. Check your network connection or proxy settings';

  @override
  String get networkTlsError =>
      'Secure connection failed. The server\'s certificate may be invalid, or the connection is being intercepted';

  @override
  String get networkCancelledError => 'The request was cancelled';

  @override
  String networkAccessDeniedError(Object code) {
    return 'The server denied access (HTTP $code). The link may have expired, or the credentials are wrong';
  }

  @override
  String networkNotFoundError(Object code) {
    return 'Nothing was found at this address (HTTP $code). Check that the URL is correct';
  }

  @override
  String get networkRateLimitedError =>
      'Too many requests (HTTP 429). Wait a moment and try again';

  @override
  String networkServerError(Object code) {
    return 'The server ran into a problem (HTTP $code). Try again later';
  }

  @override
  String networkBadResponseError(Object code) {
    return 'The server rejected the request (HTTP $code)';
  }

  @override
  String networkRequestFailed(Object detail) {
    return 'Network request failed: $detail';
  }

  @override
  String get invalidBackupFile => 'Invalid backup file';

  @override
  String backupTooManyFiles(Object count) {
    return 'Backup exceeds the limit of $count files';
  }

  @override
  String backupTooLarge(Object size) {
    return 'Backup exceeds the $size MB uncompressed size limit';
  }

  @override
  String get pruneCache => 'Prune cache';

  @override
  String get backupAndRestore => 'Backup and restore';

  @override
  String get restore => 'Restore';

  @override
  String get restoreSuccess => 'Restore successful';

  @override
  String get restoreOnlyConfig => 'Restore profiles only';

  @override
  String get restoreAllData => 'Restore all data';

  @override
  String get addProfile => 'Add profile';

  @override
  String get delayTest => 'Delay test';

  @override
  String get confirmExitWindow =>
      'Are you sure you want to exit the current window?';

  @override
  String get optional => 'Optional';

  @override
  String get expectedStatus => 'Expected status';

  @override
  String get strategy => 'Strategy';

  @override
  String get helperCorruptTip =>
      'Helper service unavailable; TUN mode cannot be enabled. Reinstall MewBox to restore it.';

  @override
  String get helperInsecureDirTip =>
      'The folder the Helper is copied to (MewBoxHelperService under Program Files) can be modified by other accounts, so the Helper service cannot be registered. Check that folder\'s permissions and try again.';

  @override
  String get tunAuthorizationFailed =>
      'TUN could not be authorized, so it is not used in this run.';

  @override
  String get sudoPasswordTitle => 'Enter your password for sudo';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows refused to run sing-box.exe (error $code). An app control policy such as Smart App Control or AppLocker blocks unsigned programs; allow MewBox in that policy or turn it off, then try again.';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Windows Smart App Control blocked sing-box.exe because it is not signed. Open Windows Security → App & browser control → Smart App Control settings, choose Off, then start MewBox again. Smart App Control cannot be turned back on without reinstalling Windows.';

  @override
  String get basicInfo => 'Basic info';

  @override
  String get iconUrl => 'Icon URL';

  @override
  String get iconRecords => 'Icon records';

  @override
  String get custom => 'Custom';

  @override
  String get timeout => 'Timeout';

  @override
  String get delayFailed => 'Failed';

  @override
  String get invalidHostContent => 'Enter a domain or an IP address';

  @override
  String get locationPermissionRequired => 'Location permission required';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. Open System Settings > Privacy & Security\n2. Choose Location Services\n3. Find and check $appName in the list\n\nWhen you are done, return to the app to continue. Thank you for your cooperation.';
  }

  @override
  String get prerequisites => 'Prerequisites';

  @override
  String get ignoreBatteryOptimization => 'Ignore battery optimization';

  @override
  String get locationPermission => 'Location permission';

  @override
  String get locationPermissionDesc =>
      'The system requires location permission to read the Wi-Fi name. On Android choose \"Allow all the time\", otherwise the Wi-Fi name cannot be read while the app is in the background.';

  @override
  String get excludeSsids => 'Exclude SSIDs';

  @override
  String get excludeSsidsDesc =>
      'When connected to Wi-Fi with an excluded SSID, the app\'s running state switches automatically.';

  @override
  String get ssidsEmpty => 'SSIDs are empty';

  @override
  String get onDemand => 'On demand';

  @override
  String get locationPermissionDeniedMessage =>
      'Location permission was denied, so the current Wi-Fi name cannot be read. Please enable location permission manually in system settings.';

  @override
  String get addSsid => 'Add SSID';

  @override
  String get editSsid => 'Edit SSID';

  @override
  String get authorized => 'Authorized';

  @override
  String get tapToAuthorize => 'Tap to authorize';

  @override
  String get suspended => 'Suspended…';

  @override
  String get resourceUpdateInterval => 'Auto-update interval';

  @override
  String get resourceUpdateIntervalTip =>
      'The auto-update interval must be greater than 0';

  @override
  String get hours => 'hours';

  @override
  String get minutes => 'minutes';

  @override
  String get changelogBreaking => 'Breaking changes';

  @override
  String get changelogFeatures => 'New features';

  @override
  String get changelogFixes => 'Bug fixes';

  @override
  String get changelogPerformance => 'Performance';

  @override
  String get changelogReverts => 'Reverts';

  @override
  String get close => 'Close';

  @override
  String get back => 'Back';

  @override
  String get minimize => 'Minimize';

  @override
  String get maximize => 'Maximize';

  @override
  String get unmaximize => 'Restore down';

  @override
  String get pinWindow => 'Pin window';

  @override
  String get unpinWindow => 'Unpin window';

  @override
  String get exitFullScreen => 'Exit full screen';

  @override
  String get torch => 'Flashlight';

  @override
  String get pickFromAlbum => 'Choose from album';

  @override
  String get scrollToSelected => 'Scroll to selected';

  @override
  String viewAllInApp(Object count) {
    return 'View all in app ($count total)';
  }

  @override
  String get showMore => 'Expand';

  @override
  String get showLess => 'Collapse';

  @override
  String get previousMatch => 'Previous match';

  @override
  String get nextMatch => 'Next match';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get noSearchResults => 'No matching results';

  @override
  String get noActiveConnections => 'No active connections';

  @override
  String get noFailedConnections => 'No failed connections';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get authorize => 'Authorize';

  @override
  String get installedAppsPermissionRequired => 'App list permission required';

  @override
  String get installedAppsPermissionDesc =>
      'This system hides the installed app list until the permission is granted. Authorize it to configure the per-app proxy.';

  @override
  String get installedAppsPermissionDeniedMessage =>
      'The app list permission was denied, so installed apps cannot be listed. Please grant it manually in system settings.';

  @override
  String get outboundIp => 'Outbound IP';

  @override
  String get ipAddress => 'IP address';

  @override
  String get ipQualityGood => 'Good';

  @override
  String get ipQualityNormal => 'Normal';

  @override
  String get ipQualityRisky => 'Risky';

  @override
  String get ipType => 'Type';

  @override
  String get ipTypeResidential => 'Residential';

  @override
  String get ipTypeMobile => 'Mobile network';

  @override
  String get ipTypeBusiness => 'Business';

  @override
  String get ipTypeHosting => 'Data center';

  @override
  String get ipFlagProxy => 'Proxy';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => 'Abuse history';

  @override
  String get ipOrganization => 'Organization';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySources => 'Sources';

  @override
  String get ipQualityFailed => 'Couldn\'t determine the IP type';

  @override
  String get ipQualityRetry => 'Check again';

  @override
  String get ipSourceNoType => 'No type';

  @override
  String get ipSourceRateLimited => 'Rate limited';

  @override
  String get ipSourceIpMismatch => 'Different outbound IP';

  @override
  String get ipScore => 'Purity';

  @override
  String get ipScoreBreakdown => 'Score breakdown';

  @override
  String get ipScoreClear => 'None';

  @override
  String ipScoreHits(Object hits, Object total) {
    return '$hits/$total sources';
  }

  @override
  String get ipScoreUnavailable => 'No score';

  @override
  String get ipScoreNoDeductions => 'Nothing deducted';

  @override
  String get hideIp => 'Hide IP';

  @override
  String get editorUnavailable => 'Editor unavailable';

  @override
  String get replace => 'Replace';

  @override
  String get replaceAll => 'Replace all';

  @override
  String get cameraPermissionRequired => 'Camera permission required';

  @override
  String get cameraPermissionDesc =>
      'Allow camera access in system settings to scan QR codes, or choose a QR code image from the album.';

  @override
  String get cameraUnavailable => 'Camera unavailable';

  @override
  String get retry => 'Retry';

  @override
  String get invalidProfileQrcode =>
      'This QR code doesn\'t contain a profile link';

  @override
  String get answers => 'Answers';

  @override
  String get error => 'Error';

  @override
  String get cache => 'Cache';

  @override
  String get no => 'No';

  @override
  String get emptyFallback => 'Empty fallback';

  @override
  String get nodes => 'Nodes';

  @override
  String get fontSize => 'Size';

  @override
  String get large => 'Large';

  @override
  String get extraLarge => 'Extra large';

  @override
  String get switchProfile => 'Switch profile';

  @override
  String get lastUpdated => 'Last updated';

  @override
  String get filters => 'Filters';

  @override
  String get label => 'Label';

  @override
  String get regex => 'Regex';

  @override
  String get matchCase => 'Match case';

  @override
  String get iconSets => 'Icon sets';

  @override
  String get invalidIconSet => 'Not a valid icon set';

  @override
  String get recommendedIcons => 'Suggested';

  @override
  String get localImage => 'Local image';

  @override
  String get iconSetsEmptyTip =>
      'No icon sets yet. Add them in Custom profile resources → Icon sets';

  @override
  String get outbound => 'Outbound';

  @override
  String get initFailed => 'Startup failed';

  @override
  String get initFailedTip =>
      'MewBox ran into an error while starting and can\'t continue. Copy the details to report the problem. If it keeps happening, clearing the data usually lets the app start again.';

  @override
  String get errorDetails => 'Error details';

  @override
  String get stackTrace => 'Stack trace';

  @override
  String get clearDataAndExitTip =>
      'This deletes all profiles, settings, and local data, then closes the app. Open it again to start fresh.';

  @override
  String clearDataFailed(Object detail) {
    return 'Couldn\'t clear the data: $detail';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get skipCertVerify => 'Skip certificate verification';

  @override
  String failedItem(Object label, Object message) {
    return '$label: $message';
  }

  @override
  String failedCount(Object count) {
    return '$count items failed. Tap to view';
  }

  @override
  String get peers => 'Peers';

  @override
  String get hostname => 'Hostname';

  @override
  String get protocol => 'Protocol';

  @override
  String get plugin => 'Plugin';

  @override
  String get privateKey => 'Private key';

  @override
  String get token => 'Token';

  @override
  String get padding => 'Padding';

  @override
  String get required => 'Required';

  @override
  String get currentOutboundDesc =>
      'Holds the start button and can\'t be removed';

  @override
  String get running => 'Running';

  @override
  String get notRunning => 'Not running';

  @override
  String trafficPeak(Object value) {
    return 'Peak $value';
  }

  @override
  String trafficTotal(Object value) {
    return 'Total $value';
  }

  @override
  String get ipQuality => 'Quality';

  @override
  String get ipTypeResidentialShort => 'Home';

  @override
  String get ipTypeMobileShort => 'Mobile';

  @override
  String get ipTypeBusinessShort => 'Office';

  @override
  String get ipTypeHostingShort => 'Server';

  @override
  String get ipQualityGoodShort => 'Good';

  @override
  String get ipQualityNormalShort => 'Normal';

  @override
  String get ipQualityRiskyShort => 'Risky';

  @override
  String get ipTypeUnknown => 'Unknown type';

  @override
  String get tapIconToRetry => 'Tap the icon to retry';

  @override
  String get networkTakeover => 'Traffic takeover';

  @override
  String portValue(Object port) {
    return 'Port $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count issues',
      one: '1 issue',
    );
    return '$_temp0';
  }

  @override
  String get serviceAllAvailable => 'All available';

  @override
  String get serviceShownOnDashboard => 'Shown on the dashboard';

  @override
  String groupTimeoutCount(Object count) {
    return '$count timed out';
  }

  @override
  String get groupCountUnit => 'groups';

  @override
  String groupCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return '$_temp0';
  }

  @override
  String get proxyGroupsAfterStart =>
      'Groups show up here once the core starts';

  @override
  String get usedShort => 'used';

  @override
  String profileUpdatedAt(Object time) {
    return 'Updated $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Expires $date, $_temp0 left';
  }

  @override
  String profileDaysLeft(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String get target => 'Target';

  @override
  String get outboundExit => 'Exit';

  @override
  String get duration => 'Duration';

  @override
  String get traffic => 'Traffic';

  @override
  String get result => 'Result';

  @override
  String get elapsed => 'Took';

  @override
  String get connectionStats => 'Connection stats';

  @override
  String get connectionStatsDesc =>
      'Live connections, recent requests and DNS queries';

  @override
  String get memoryInfoDesc => 'Memory the app and the core use';

  @override
  String get done => 'Done';

  @override
  String get dashboardAddableSection => 'Available to add';

  @override
  String get statusCardSettings => 'Status card settings';

  @override
  String get statusExitAddress => 'Exit IP check';

  @override
  String get statusExitAddressDesc =>
      'When off, the card shows the run time, profile and outbound mode';

  @override
  String get statusStyleClassic => 'Classic';

  @override
  String get statusStyleBloom => 'Bloom';

  @override
  String dashboardReplaceCard(Object name) {
    return 'Replace $name';
  }

  @override
  String get clearDnsCache => 'Clear DNS cache';

  @override
  String get dnsCacheCleared => 'DNS cache cleared';

  @override
  String get clearDnsCacheFailed => 'Failed to clear DNS cache';

  @override
  String get select => 'Select';

  @override
  String get method => 'Method';

  @override
  String get response => 'Response';

  @override
  String get overview => 'Overview';

  @override
  String get viewAll => 'View all';

  @override
  String get closeConnection => 'Close connection';

  @override
  String get copyHost => 'Copy host';

  @override
  String get copyDestination => 'Copy destination';

  @override
  String get openSettings => 'Open settings';

  @override
  String get arguments => 'Arguments';

  @override
  String get downloadingUpdate => 'Downloading update';

  @override
  String get updateFailed => 'Update failed';

  @override
  String get updateDownloadTest => 'Update download test';

  @override
  String get liveStatusTest => 'Live status cards test';

  @override
  String get updateDownloadStarted =>
      'Downloading the update. Follow its progress on the dashboard.';

  @override
  String get updateReady => 'Update ready';

  @override
  String get updateReadyTip => 'The update has downloaded. Tap to install it.';

  @override
  String get stopUpdateDownloadTip => 'Stop downloading the update?';

  @override
  String get forceRestartCoreAsk => 'Force restart the core?';

  @override
  String get forceRestartCoreAskDesc => 'Connections in progress will drop';

  @override
  String get stopUpdateDownloadDesc => 'What has downloaded is deleted';

  @override
  String get stopDownload => 'Stop';

  @override
  String get updateInstallFailed =>
      'The update could not be installed. You can download it from the release page instead.';

  @override
  String get updateNotVerified =>
      'The downloaded update could not be verified.';

  @override
  String get updateRestartTip =>
      'MewBox closes to install the update and opens again when it is done.';

  @override
  String get updateDownloadFailed => 'The update could not be downloaded.';

  @override
  String get updateFileMissing =>
      'The update file is not in the release. Download it from the release page.';

  @override
  String get liveStatus => 'Live status';

  @override
  String get coreDisconnected => 'Core disconnected';

  @override
  String get serviceStillRunning =>
      'The service is still running. Reconnect to the core to manage it.';

  @override
  String get coreStopped => 'Core stopped';

  @override
  String get coreStoppedDesc => 'The app lost its connection to the core';

  @override
  String coreStoppedWithReason(Object reason) {
    return 'The app lost its connection to the core: $reason';
  }

  @override
  String get coreUnavailableTip =>
      'The core is not running. Try again once it has started.';

  @override
  String get coreUnsupportedTip => 'The sing-box core does not support this.';

  @override
  String get modeUnavailableTip =>
      'The current profile has no rules for this mode.';

  @override
  String mixedPortReset(Object value, Object port) {
    return 'The mixed port cannot be $value, so it was set back to $port';
  }

  @override
  String get restartCore => 'Restart core';

  @override
  String get installUpdate => 'Install update';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '$index of $count';
  }

  @override
  String get coreStarting => 'Starting core';

  @override
  String get coreStartingDesc => 'Connecting to the core';

  @override
  String get coreRunning => 'Core running';

  @override
  String get coreRunningDesc => 'The app is connected to the core';

  @override
  String get forceRestartCore => 'Force restart';

  @override
  String get configWarnings => 'Config warnings';

  @override
  String configWarningsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count warnings from loading the config',
      one: '1 warning from loading the config',
    );
    return '$_temp0';
  }

  @override
  String configWarningNodes(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nodes',
      one: '1 node',
    );
    return '$_temp0';
  }

  @override
  String configWarningPlaces(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return '$_temp0';
  }

  @override
  String get httpPort => 'HTTP port';

  @override
  String get dnsServer => 'DNS server';

  @override
  String get serviceFaults => 'Services not started';

  @override
  String serviceFaultsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count services did not start',
      one: '1 service did not start',
    );
    return '$_temp0';
  }

  @override
  String get faultAddressInUse => 'The address is already in use.';

  @override
  String get faultAddressNotAvailable =>
      'The address is not available on this device.';

  @override
  String get faultPermissionDenied => 'Permission denied.';

  @override
  String get tunStartFailed =>
      'TUN could not start and will not be tried again in this run.';

  @override
  String get vpnPermissionNotGranted =>
      'VPN permission was not granted, so the VPN did not start. An always-on VPN set for another app also blocks it.';

  @override
  String get vpnServiceStartFailed => 'The VPN service could not start.';

  @override
  String vpnServiceStartFailedReason(Object reason) {
    return 'The VPN service could not start: $reason';
  }

  @override
  String get statusCode => 'Status code';

  @override
  String get meshNetworks => 'Mesh network';

  @override
  String get tailnetSettings => 'Tailscale settings';

  @override
  String get tailnetViewStatus => 'View Tailscale status';

  @override
  String get tailnetThisDevice => 'This device';

  @override
  String get tailnetEnableHint =>
      'Enable Tailscale to connect to devices on your network.';

  @override
  String get tailnetWaiting => 'Waiting for service';

  @override
  String get tailnetLoginFailed => 'Sign-in failed';

  @override
  String get tailnetStartHint =>
      'Tailscale will connect automatically when the MewBox service starts.';

  @override
  String get tailnetRetryHint =>
      'Retrying checks the Tailscale status again without restarting the connection.';

  @override
  String get tailnetFailureHint =>
      'Check your network connection and control server address.';

  @override
  String get tailnetWatchFailed => 'Could not read the network status';

  @override
  String get tailnetEmpty => 'No other devices';

  @override
  String get tailnetPeerGone => 'This device is no longer available.';

  @override
  String get tailnetCurrentExit => 'Current exit';

  @override
  String get tailnetExitOption => 'Can be an exit';

  @override
  String tailnetRouteCount(Object count) {
    return 'Subnet routes ($count)';
  }

  @override
  String get tailnetNoExit => 'No exit node';

  @override
  String get tailnetUnavailable => 'Unavailable';

  @override
  String get tailnetNoCandidates => 'No available devices';

  @override
  String tailnetSwitching(Object name) {
    return 'Switching to $name…';
  }

  @override
  String get tailnetSend => 'Sent';

  @override
  String get tailnetReceive => 'Received';

  @override
  String get tailnetOff => 'Off';

  @override
  String get tailnetIdle => 'Connects once started';

  @override
  String get needsSignIn => 'Sign-in needed';

  @override
  String get needsApproval => 'Awaiting approval';

  @override
  String get tailnetFailed => 'Error';

  @override
  String get signIn => 'Sign in';

  @override
  String get exitNode => 'Exit node';

  @override
  String get meshDevices => 'Devices';

  @override
  String onlineOfTotal(Object online, Object total) {
    return '$online/$total online';
  }

  @override
  String get meshExitNodeNote =>
      'The exit node only carries traffic that rules or proxy groups send to TAILSCALE.';

  @override
  String get deviceName => 'Device name';

  @override
  String get controlServer => 'Control server';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutTailscaleTip =>
      'This device leaves the tailnet until you sign in again.';

  @override
  String onlineDevices(Object count) {
    return 'Online $count';
  }

  @override
  String offlineDevices(Object count) {
    return 'Offline $count';
  }

  @override
  String lastSeenAt(Object time) {
    return 'Last seen $time';
  }

  @override
  String get subnetRoutes => 'Subnet routes';

  @override
  String get keyExpiry => 'Key expiry';

  @override
  String get ping => 'Ping';

  @override
  String pingRelayed(Object via) {
    return 'Relayed via $via';
  }

  @override
  String pingViaPeer(Object via) {
    return 'Relayed by peer $via';
  }

  @override
  String get tailnetConnectedTitle => 'Tailscale connected';

  @override
  String get tailnetConnectingTitle => 'Connecting to Tailscale';

  @override
  String get tailnetConnectingDesc =>
      'Getting network details from the control server.';

  @override
  String get tailnetSignInTitle => 'Sign in to Tailscale';

  @override
  String get tailnetSignInDesc =>
      'It connects once you finish signing in in the browser.';

  @override
  String get tailnetSignInPending => 'Getting sign-in link…';

  @override
  String get tailnetApprovalTitle => 'Waiting for admin approval';

  @override
  String get tailnetApprovalDesc =>
      'You are signed in. It connects once an admin approves this device.';

  @override
  String get tailnetFailedTitle => 'Tailscale could not connect';

  @override
  String get notSignedIn => 'Not signed in';

  @override
  String thisDeviceAddress(Object address) {
    return 'This device $address';
  }

  @override
  String exitNodeNamed(Object name) {
    return 'Exit node: $name';
  }

  @override
  String get shareLinkUnsupportedTip =>
      'Share links are not supported. Use a native sing-box JSON config.';

  @override
  String profileNotJsonTip(Object detail) {
    return 'The profile is not valid sing-box JSON: $detail';
  }

  @override
  String get profileNotObjectTip =>
      'The top level of a sing-box config must be a JSON object.';

  @override
  String get clashProfileUnsupportedTip =>
      'Clash configs are not supported. Use a native sing-box JSON config.';

  @override
  String get profileNotUtf8Tip => 'The profile is not UTF-8 text.';

  @override
  String overrideNotJsonTip(Object detail) {
    return 'The override is not valid JSON: $detail';
  }

  @override
  String get overrideNotObjectTip =>
      'The top level of the override must be a JSON object.';

  @override
  String get inboundsNotListTip => 'inbounds must be an array.';

  @override
  String get configCheckFailed => 'Config check failed.';

  @override
  String configCheckFailedTip(Object detail) {
    return 'Config check failed: $detail';
  }

  @override
  String scriptFailedTip(Object detail) {
    return 'The script failed: $detail';
  }

  @override
  String get scriptNotObjectTip =>
      'The script’s main(config) must return a JSON object.';

  @override
  String scriptNotJsonTip(Object detail) {
    return 'The script did not return valid JSON: $detail';
  }

  @override
  String get scriptMissingTip =>
      'The script this profile uses no longer exists. Choose another one.';

  @override
  String get coreStartTimeoutTip =>
      'sing-box did not start in time: its Clash API did not answer.';

  @override
  String singBoxExitedTip(Object code) {
    return 'sing-box exited unexpectedly (exit code $code)';
  }

  @override
  String get singBoxStopFailedTip => 'sing-box could not be stopped';

  @override
  String get singBoxHelperExitedTip =>
      'sing-box, run by the Helper, exited unexpectedly';

  @override
  String get singBoxNoReleaseTip =>
      'There is no official sing-box release for this platform';

  @override
  String get singBoxChecksumTip =>
      'The downloaded sing-box failed its SHA-256 check';

  @override
  String singBoxWrongVersionTip(Object installed, Object version) {
    return 'sing-box $installed was installed, but $version was expected';
  }

  @override
  String get singBoxNoBinaryTip =>
      'The sing-box release archive has no sing-box binary';

  @override
  String singBoxDownloadFailedTip(Object detail) {
    return 'Couldn’t download sing-box: $detail';
  }

  @override
  String get singBoxMissingTip =>
      'This build does not include the sing-box core';

  @override
  String get tailscalePingTimeoutTip => 'Tailscale ping timed out';

  @override
  String get tailscalePingFailedTip => 'Tailscale ping failed';

  @override
  String get vpnService => 'VPN service';

  @override
  String get allowBypass => 'Allow VPN bypass';

  @override
  String get vpnHttpProxy => 'System HTTP proxy';

  @override
  String get dynamicNotification => 'Dynamic notification';

  @override
  String get managedPerAppProxy => 'Exclude China apps';

  @override
  String managedPerAppProxyCount(Object count) {
    return 'Exclude China apps ($count excluded)';
  }

  @override
  String get addToggleShortcut => 'Add home screen shortcut';

  @override
  String get shortcutUnsupported => 'This launcher can’t pin shortcuts';

  @override
  String get memoryProtection => 'Memory protection';

  @override
  String get oomKillerEnabled => 'Enable memory protection';

  @override
  String get oomKillerDisabled => 'Disable core memory killer';

  @override
  String get memoryLimit => 'Memory limit';

  @override
  String get memoryLimitRangeTip =>
      'The memory limit must be between 10 and 4096 MiB';

  @override
  String get restartVpnToApply => 'Restart the VPN to apply this change';

  @override
  String importProfileFileTip(Object name) {
    return 'Add a profile from $name?';
  }

  @override
  String get unsupportedProfileFile =>
      'This file holds no sing-box profile MewBox can import';
  String get extend => 'Extend';

  @override
  String get extendAdditions => 'Additions';

  @override
  String get extendAdditionsDesc =>
      'Added after the script runs. Route and DNS rules go ahead of the profile’s own; every other entry is added after the profile’s, replacing one with the same tag.';

  @override
  String get extendOutbounds => 'Outbounds';

  @override
  String get extendEndpoints => 'Endpoints';

  @override
  String get extendRouteRules => 'Route rules';

  @override
  String get extendDnsServers => 'DNS servers';

  @override
  String get extendDnsRules => 'DNS rules';

  @override
  String get jsonOverride => 'JSON override';

  @override
  String get jsonOverrideDesc =>
      'Merged onto the profile before the script runs: objects merge key by key, anything else, arrays included, replaces what is there, and null removes the key.';

  @override
  String get goToConfigureScript => 'Go to script configuration';

  @override
  String extendNotJsonTip(Object detail) {
    return 'The extension is not valid JSON: $detail';
  }

  @override
  String get extendNotObjectTip =>
      'The top level of the extension must be a JSON object.';

  @override
  String extendNotListTip(Object section) {
    return '$section must be a list of JSON objects.';
  }

  @override
  String get tailnetStopTip =>
      'Any active Tailscale connection will end. This device won’t reconnect automatically.';

  @override
  String get tailnetJoinAgain =>
      'Tailscale will restart the connection process. You may need to sign in or request approval again.';

  @override
  String get tailnetReconnectTip => 'Tailscale will disconnect and reconnect.';

  @override
  String get tailnetMayInterrupt =>
      'This may interrupt the current Tailscale connection.';

  @override
  String get tailnetSignInAgain => 'You may need to sign in again.';

  @override
  String get tailnetTurnOff => 'Turn off Tailscale?';

  @override
  String get tailnetChange => 'Change Tailscale settings?';

  @override
  String get tailnetReconnect => 'Change and reconnect';

  @override
  String get enableTailscale => 'Enable Tailscale';

  @override
  String get meshTunOffNote =>
      'Without TUN, only apps that use the proxy can reach this network.';

  @override
  String get ephemeralDevice => 'Ephemeral device';

  @override
  String get tailnetRouting => 'Routing';

  @override
  String get acceptSubnetRoutes => 'Accept subnet routes';

  @override
  String get exitNodeLanAccess => 'Allow LAN access with an exit node';

  @override
  String get tailnetProxy => 'Upstream proxy';

  @override
  String get tailnetProxyNoProfile => 'Select a profile to set a proxy.';

  @override
  String tailnetProxyNote(Object name) {
    return 'Tailscale uses this proxy for its own connections. This setting applies only to “$name”. Each profile has its own setting.';
  }

  @override
  String get optionalUsesOfficialControl =>
      'Optional, empty uses official Tailscale';

  @override
  String optionalUsesNamed(Object name) {
    return 'Optional, empty uses $name';
  }

  @override
  String get tailnetOfficial => 'Tailscale';

  @override
  String get signOutAuthKeyTip =>
      'This node’s auth key won’t be used automatically again on this device.';

  @override
  String get authKey => 'Auth key';

  @override
  String get tailnetBrowser => 'Sign in with a browser';

  @override
  String tailnetSavedExit(Object name) {
    return 'Saved exit node: $name';
  }

  @override
  String get clearText => 'Clear';

  @override
  String get tailnetProfileOwned =>
      'The current profile has its own Tailscale endpoint, which runs as the profile sets it. These settings apply only to profiles without one.';

  @override
  String get advertiseRoutes => 'Advertised routes';

  @override
  String get advertiseRoutesNote =>
      'Advertised subnets are offered to the tailnet through this device once approved in the admin console.';

  @override
  String get invalidCidr => 'Enter a CIDR such as 192.168.1.0/24';

  @override
  String get tailnetQrTip =>
      'Scan with a signed-in device to sign this device in.';
  String get addedRules => 'Added rules';

  @override
  String get globalAdvancedSwitch => 'Apply to all profiles';

  @override
  String get globalAdvancedDesc =>
      'Added to every profile after its script runs and before the profile’s own Extend, which wins on the same tag. While off, nothing is added.';

  @override
  String get dnsNameservers => 'Nameservers';

  @override
  String get dnsNameserversDesc =>
      'Separate with commas: 223.5.5.5, tcp://, tls://, quic://, https://…/dns-query, h3://, dhcp://auto or local. The first becomes the final server; one given by domain is resolved through the bootstrap server.';

  @override
  String get dnsBootstrap => 'Bootstrap server';

  @override
  String get dnsBootstrapIpTip =>
      'The bootstrap server must be an IP address or local';

  @override
  String get dnsStrategy => 'Domain strategy';

  @override
  String get dnsDisableCache => 'Disable cache';

  @override
  String get dnsDisableExpire => 'Disable cache expiry';

  @override
  String get dnsIndependentCache => 'Independent cache';

  @override
  String get dnsOptimistic => 'Optimistic cache';

  @override
  String get dnsReverseMapping => 'Reverse mapping';

  @override
  String get dnsCacheCapacity => 'Cache capacity';

  @override
  String get dnsClientSubnet => 'Client subnet';

  @override
  String get dnsOptionsDesc =>
      'Default keeps the profile’s own value. Independent cache is deprecated in sing-box 1.14, and optimistic cache conflicts with disabling the cache or its expiry.';

  @override
  String get fakeIpInet4Range => 'IPv4 range';

  @override
  String get fakeIpInet6Range => 'IPv6 range';

  @override
  String get fakeIpFilter => 'Excluded domains';

  @override
  String get fakeIpDesc =>
      'A and AAAA queries get a fake address from the range, except for domains ending in an excluded suffix. The profile still needs inbound sniffing and DNS hijacking.';

  @override
  String get editAsJson => 'Edit as JSON';

  @override
  String get addedRulesDesc =>
      'Go ahead of the profile’s own route rules. A rule naming an outbound or rule set the profile lacks is skipped for that profile.';

  @override
  String get matchType => 'Match type';

  @override
  String get joinSelectors => 'Add to selector groups';

  @override
  String get customProxiesDesc =>
      'sing-box outbounds and endpoints added to every profile, replacing one with the same tag. Added to selector groups, they can be picked in each selector.';

  @override
  String get ruleSetFormat => 'Format';

  @override
  String get ruleSetPath => 'File path';

  @override
  String get downloadDetour => 'Download via';

  @override
  String get tag => 'Tag';

  @override
  String get entryType => 'Type';

  @override
  String get ruleSetsDesc =>
      'Added to every profile, replacing one with the same tag. Reference the tag from Added rules or DNS rules; sing-box downloads a remote one itself.';

  @override
  String get tunDnsHijack => 'Hijack DNS in TUN';

  @override
  String get tunDnsHijackDesc =>
      'With TUN on, DNS queries to port 53 go to sing-box\'s DNS. A profile with a hijack-dns rule of its own is left as it is.';

  @override
  String get ruleSetImportDesc =>
      'Import copies the file into the app\'s data directory and names it by a path inside it, which a TUN run with elevated rights can read.';

  @override
  String get ruleSetOutsideTip =>
      'A local rule set outside the app\'s data directory may be unreadable to a TUN run with elevated rights, macOS\'s privacy protection especially. Import it again to copy it in.';

  @override
  String elevatedInsecureFeatureTip(Object feature) {
    return '$feature is considered insecure while sing-box runs with elevated rights, so it was not started.';
  }

  @override
  String elevatedExternalPathTip(Object path) {
    return 'Access to $path (outside of sing-box’s working directory) is considered insecure while sing-box runs with elevated rights, so it was not started. Move the file into the working directory.';
  }
}
