import 'package:flutter_test/flutter_test.dart';
import 'package:mostaqem/src/core/posthog/posthog.dart';

void main() {
  String linux(
    String exe, {
    Map<String, String> env = const {},
    Set<String> files = const {},
  }) => installChannel(
    os: 'linux',
    executable: exe,
    environment: env,
    exists: files.contains,
  );

  test('linux channels', () {
    expect(linux('/tmp/x/mostaqem', env: {'APPIMAGE': '/a'}), 'appimage');
    expect(linux('/home/u/mostaqem/mostaqem'), 'tarball');
    expect(
      linux('/usr/share/mostaqem/mostaqem', files: {'/var/lib/pacman/local'}),
      'aur',
    );
    expect(
      linux(
        '/usr/share/mostaqem/mostaqem',
        files: {'/var/lib/dpkg/info/mostaqem.list'},
      ),
      'deb',
    );
    expect(linux('/usr/share/mostaqem/mostaqem'), 'rpm');
  });

  test('windows store and macos dmg', () {
    expect(
      installChannel(
        os: 'windows',
        executable: r'C:\Program Files\WindowsApps\Mostaqem\mostaqem.exe',
        environment: const {},
        exists: (_) => false,
      ),
      'microsoft_store',
    );
    expect(
      installChannel(
        os: 'macos',
        executable: '/Applications/Mostaqem.app/Contents/MacOS/Mostaqem',
        environment: const {},
        exists: (_) => false,
      ),
      'dmg',
    );
  });
}
