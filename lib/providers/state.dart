import 'dart:async';
import 'dart:collection';

import 'package:collection/collection.dart';
import 'package:mew_box/common/common.dart';
import 'package:mew_box/common/mitm_module_file.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/database/database.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/custom_profile_issues.dart';
import 'package:mew_box/models/custom_proxy_names.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart'
    show EqualUnmodifiableListView;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'app.dart';
import 'config.dart';
import 'core.dart';
import 'database.dart';
import 'mitm.dart';
import 'tailnet.dart';

part 'generated/state.g.dart';
part 'state/proxies.dart';
part 'state/navigation.dart';
part 'state/system.dart';
part 'state/theme.dart';
part 'state/profile.dart';
part 'state/custom.dart';
