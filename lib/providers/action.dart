import 'dart:async';
import 'dart:convert' show jsonDecode, utf8;
import 'dart:io';

import 'package:clock/clock.dart' show clock;
import 'package:dio/dio.dart' show CancelToken, DioException;
import 'package:mew_box/core/desktop/privilege.dart';
import 'package:mew_box/database/backup.dart';
import 'package:mew_box/providers/app_data.dart';
import 'package:mew_box/common/common.dart';
import 'package:mew_box/common/macos_update.dart';
import 'package:mew_box/common/release_asset.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/core/singbox/advanced.dart'
    show SingBoxAdvanced, SingBoxTags, noSingBoxTags, singBoxTagsOf;
import 'package:mew_box/core/singbox/config.dart'
    show
        SingBoxProfile,
        parseSingBoxExtend,
        parseSingBoxOverride,
        scriptSingBoxProfile;
import 'package:mew_box/core/singbox/tailscale.dart'
    show TailnetProxies, tailnetProxiesOf;
import 'package:mew_box/database/database.dart';
import 'package:mew_box/database/usage.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/plugins/app.dart';
import 'package:mew_box/plugins/service.dart';
import 'package:mew_box/providers/actions/setup_runtime.dart';
import 'package:mew_box/providers/actions/system_exit.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' show join;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'actions/common.dart';
part 'actions/setup.dart';
part 'actions/setup_profile.dart';
part 'actions/setup_apply.dart';
part 'actions/setup_tun.dart';
part 'actions/setup_restart.dart';
part 'actions/setup_run.dart';
part 'actions/run_clock.dart';
part 'actions/core_general.dart';
part 'actions/backup.dart';
part 'actions/core.dart';
part 'actions/system.dart';
part 'actions/store.dart';
part 'actions/theme.dart';
part 'actions/proxies.dart';
part 'actions/profiles.dart';
part 'actions/scripts.dart';
part 'actions/icon_sets.dart';
part 'actions/resources.dart';
part 'actions/update.dart';
part 'actions/updating.dart';
part 'actions/usage.dart';
part 'generated/action.g.dart';
