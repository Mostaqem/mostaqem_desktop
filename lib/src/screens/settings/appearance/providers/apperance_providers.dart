import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/shared/cache/cache_helper.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'apperance_providers.g.dart';

@riverpod
class UserSeedColor extends _$UserSeedColor {
  @override
  Color? build() {
    final getColor = CacheHelper.getInt('color');
    if (getColor == null) {
      return null;
    }
    final userColor = Color(getColor);
    return userColor;
  }

  void setColor(Color color) {
    state = color;
    unawaited(CacheHelper.setInt('color', color.toARGB32()));
  }

  void clear() {
    state = null;
    unawaited(CacheHelper.remove('color'));
  }
}

@riverpod
class IsDynamic extends _$IsDynamic {
  @override
  bool build() {
    final isCached = CacheHelper.getBool('isDynamic');
    if (isCached != null) {
      return isCached;
    }
    return true;
  }

  void toggle({required bool value}) {
    state = value;
    unawaited(CacheHelper.setBool('isDynamic', value: state));
  }
}
