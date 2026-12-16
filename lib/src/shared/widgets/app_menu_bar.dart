import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/shared/device/package_repository.dart';

Future<void> checkUpdateDialog(BuildContext context, WidgetRef ref) async {
  final updateState = await ref.watch(checkUpdateProvider.future);
  final updateAvailable = updateState == UpdateState.available;
  if (!context.mounted) return;

  return await showDialog(
    context: context,
    builder: (context) => AlertDialog(
      content: updateAvailable
          ? Text(context.tr.yes_update_available)
          : Text(context.tr.no_update_available),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr.cancel),
        ),
        Visibility(
          visible: updateAvailable,
          child: TextButton(
            onPressed: () => ref.read(downloadUpdateProvider),
            child: Text(context.tr.update),
          ),
        ),
      ],
    ),
  );
}
