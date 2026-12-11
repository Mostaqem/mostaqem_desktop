import 'dart:developer';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';

class AsyncWidget<T> extends StatelessWidget {
  const AsyncWidget({
    required this.value,
    required this.data,
    super.key,
    this.loading,
    this.error,
  });

  final AsyncValue<T> value;
  final Widget Function(T) data;
  final Widget Function()? loading;
  final Widget Function(Object error, StackTrace stackTrace)? error;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: data,
      error:
          error ??
          (e, st) {
            log('[ERROR]', error: e, stackTrace: st);
            return Center(child: Text(context.tr.something_went_wrong));
          },
      loading:
          loading ??
          () => const Center(
            heightFactor: 10,
            child: CircularProgressIndicator(),
          ),
    );
  }
}
