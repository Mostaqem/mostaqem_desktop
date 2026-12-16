import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/shared/device/package_repository.dart';

class AppLicensePage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // const WindowBarBox(),
          const SizedBox(height: 10),
          Expanded(
            child: LicensePage(
              // From pubspec.yaml, through the platform build.
              applicationVersion: ref.watch(getCurrentVersionProvider).value,
              applicationName: 'مستقيم',
            ),
          ),
        ],
      ),
    );
  }
}
