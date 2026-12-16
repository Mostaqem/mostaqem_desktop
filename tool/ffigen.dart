// Generates the Dart bindings for the C API of mostaqem_media.dll (native/):
// native/include/mostaqem_media.h, the Windows media controls, and
// native/include/mostaqem_window.h, the title bar color.
//
// Run from the project root after changing the header:
//   dart run tool/ffigen.dart
//
// ffigen needs libclang. It finds an LLVM install on its own; to use another
// libclang.dll, set LIBCLANG_PATH to its full path.
import 'dart:io';

import 'package:ffigen/ffigen.dart';

Future<void> main() async {
  final packageRoot = Platform.script.resolve('../');
  final libclang = Platform.environment['LIBCLANG_PATH'];

  final generator = FfiGenerator(
    input: Input(
      entryPoints: [packageRoot.resolve('native/include/mostaqem_media.h')],
      include: (header) => header.path.endsWith('mostaqem_media.h'),
    ),
    output: Output(
      dart: DartOutput(
        path: packageRoot.resolve(
          'lib/src/core/windows_media/mostaqem_media_bindings.g.dart',
        ),
      ),
      style: const DynamicLibraryBindings(
        wrapperName: 'MostaqemMediaBindings',
        wrapperDocComment: 'Bindings for mostaqem_media.dll (Windows SMTC).',
      ),
      preamble: '// ignore_for_file: type=lint\n',
    ),
    visitors: [
      Visitor(
        func: (node) {
          if (node.originalName.startsWith('mostaqem_media_')) {
            node.isIncluded = true;
          }
        },
        typealias: (node) {
          if (node.originalName == 'MostaqemMediaCallback') {
            node.isIncluded = TypealiasInclude.always;
          }
        },
        enumClass: (node) {
          if (node.originalName == 'MostaqemMediaEvent') {
            node.isIncluded = true;
          }
        },
      ),
    ],
  );
  final windowGenerator = FfiGenerator(
    input: Input(
      entryPoints: [packageRoot.resolve('native/include/mostaqem_window.h')],
      include: (header) => header.path.endsWith('mostaqem_window.h'),
    ),
    output: Output(
      dart: DartOutput(
        path: packageRoot.resolve(
          'lib/src/core/window/mostaqem_window_bindings.g.dart',
        ),
      ),
      style: const DynamicLibraryBindings(
        wrapperName: 'MostaqemWindowBindings',
        wrapperDocComment:
            'Bindings for the title bar API in mostaqem_media.dll (Windows).',
      ),
      preamble: '// ignore_for_file: type=lint\n',
    ),
    visitors: [
      Visitor(
        func: (node) {
          if (node.originalName.startsWith('mostaqem_window_')) {
            node.isIncluded = true;
          }
        },
      ),
    ],
  );

  final dylib = libclang == null ? null : Uri.file(libclang);
  await generator.generate(libclangDylib: dylib);
  await windowGenerator.generate(libclangDylib: dylib);
}
