import 'package:flutter_test/flutter_test.dart';
import 'package:mostaqem/src/core/posthog/posthog.dart';

/// Runs [installChannel] for [os] with a fake executable path, environment
/// and set of existing files, so every OS can be checked on any host.
String _channel(
  String os,
  String exe, {
  Map<String, String> env = const {},
  Set<String> files = const {},
}) => installChannel(
  os: os,
  executable: exe,
  environment: env,
  exists: files.contains,
);

void main() {
  group('linux', () {
    const system = '/usr/share/mostaqem/mostaqem';
    String linux(
      String exe, {
      Map<String, String> env = const {},
      Set<String> files = const {},
    }) => _channel('linux', exe, env: env, files: files);

    test('sandboxed and portable formats come from the environment', () {
      expect(linux('/app/mostaqem', env: {'FLATPAK_ID': 'x'}), 'flatpak');
      expect(linux('/snap/mostaqem/1/mostaqem', env: {'SNAP': 'x'}), 'snap');
      expect(
        linux('/tmp/.mount_x/mostaqem', env: {'APPIMAGE': 'a'}),
        'appimage',
      );
    });

    test('flatpak wins when several sandbox variables are set', () {
      expect(
        linux('/app/mostaqem', env: {'FLATPAK_ID': 'x', 'APPIMAGE': 'a'}),
        'flatpak',
      );
    });

    test('the environment wins over the install path', () {
      expect(linux(system, env: {'APPIMAGE': 'a'}), 'appimage');
    });

    test('a copy outside /usr and /opt is the tarball', () {
      expect(linux('/home/u/mostaqem/mostaqem'), 'tarball');
      expect(
        linux('/usr-local/mostaqem', files: {'/var/lib/pacman/local'}),
        'tarball',
      );
    });

    test('a system install is named after the package manager', () {
      expect(linux(system, files: {'/var/lib/pacman/local'}), 'aur');
      expect(linux(system, files: {'/var/lib/dpkg/info/mostaqem.list'}), 'deb');
      expect(linux(system), 'rpm', reason: 'neither pacman nor dpkg');
    });

    test('/opt counts as a system install', () {
      expect(
        linux('/opt/mostaqem/mostaqem', files: {'/var/lib/pacman/local'}),
        'aur',
      );
    });

    test('pacman is checked before dpkg', () {
      expect(
        linux(
          system,
          files: {'/var/lib/pacman/local', '/var/lib/dpkg/info/mostaqem.list'},
        ),
        'aur',
      );
    });
  });

  group('windows', () {
    const programFiles = r'C:\Program Files\Mostaqem\mostaqem.exe';

    test('a WindowsApps path is the Microsoft Store', () {
      expect(
        _channel('windows', r'C:\Program Files\WindowsApps\M_1\mostaqem.exe'),
        'microsoft_store',
      );
    });

    test('an uninstaller beside the exe is the installer', () {
      expect(
        _channel(
          'windows',
          programFiles,
          files: {r'C:\Program Files\Mostaqem\unins000.exe'},
        ),
        'installer',
      );
    });

    test('no uninstaller is the zip', () {
      expect(_channel('windows', programFiles), 'zip');
      expect(
        _channel('windows', programFiles, files: {r'C:\Other\unins000.exe'}),
        'zip',
        reason: 'an uninstaller in another folder does not count',
      );
    });

    test('a path without a folder does not throw', () {
      expect(_channel('windows', 'mostaqem.exe'), 'zip');
    });
  });

  group('macos', () {
    test('/Applications is the dmg', () {
      expect(
        _channel('macos', '/Applications/Mostaqem.app/Contents/MacOS/Mostaqem'),
        'dmg',
      );
    });

    test('anywhere else is other', () {
      expect(
        _channel('macos', '/Users/u/Downloads/Mostaqem.app/Contents/MacOS/M'),
        'other',
      );
    });
  });

  test('an unknown OS is other', () {
    expect(_channel('fuchsia', '/system/mostaqem'), 'other');
  });
}
