import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';

final Provider<FocusManager> focusManagerProvider = Provider(
  (ref) => FocusManager(),
);

final StateProvider<FocusNode?> textFieldFocusProvider =
    StateProvider.autoDispose<FocusNode?>((ref) => FocusNode());

final shortcutsEnabledProvider = StateProvider<bool>((ref) => true);
