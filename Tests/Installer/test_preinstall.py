"""Run the PKG hook with simulated macOS processes. Never send a real signal."""
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
HOST = '/System/Library/Frameworks/ScreenSaver.framework/PlugIns/legacyScreenSaver.appex/Contents/MacOS/legacyScreenSaver'
SAVER = '/Library/Screen Savers/ThreeBody.saver/Contents/MacOS/ThreeBody'
FILES = f'ftxt\nD0x100000F\ni12\nn{HOST}\nftxt\nD0x100000f\ni1152921500312611996\nn{SAVER}'

# Stand in for the console user and read-only system probes, including the
# transition out of Installer's privileged context. Leave matching logic intact.
STUBS = r"""
mock_stat() {
  if [ "$1" = -f%u ]; then echo "${OWNER:-501}"; else echo "$DISK"; fi
}
mock_id() { echo "${RUN_AS:-0}"; }
mock_sudo() {
  [ "$1 $2 $3 $4" = '-n -u #501 --' ] || exit 2
  shift 4
  RUN_AS="${DROP_TO:-501}" "$@"
}
mock_ioreg() { :; }
mock_plutil() {
  if [ -f inspected ] && [ "$CHANGE" = lock ]; then echo true; else echo "${LOCKED:-false}"; fi
}
mock_pgrep() {
  [ "$1 $2 $3" = '-u 501 -x' ] || return 2
  [ "$4" = legacyScreenSaver ] || return "${BUSY:-1}"
  if [ -f inspected ] && [ "$CHANGE" = exit ]; then return 1; fi
  echo 12345
  if [ "$CHANGE" = multiple ]; then echo 67890; fi
}
mock_lsof() {
  touch inspected
  if [ "$*" = '-nP -a -u 501 -p 67890 -d txt -FfDin' ]; then
    echo "$FILES"
    echo 'n/Library/Screen Savers/Other.saver/Contents/MacOS/Other'
    return 0
  fi
  [ "$*" = '-nP -a -u 501 -p 12345 -d txt -FfDin' ] || return 2
  printf '%s\n' "$FILES"
  return "${LSOF_ERROR:-0}"
}
mock_kill() {
  if [ "$1" = -0 ]; then [ "$CHANGE" = survivor ]; return; fi
  echo "$*"
}
"""


class PreinstallTests(unittest.TestCase):
    def simulate(self, volume='/', phase='preinstall', **env):
        source = (ROOT / 'script/installer/preinstall').read_text()
        for cmd in ('stat', 'id', 'sudo', 'plutil', 'pgrep'):
            source = source.replace('/usr/bin/' + cmd, 'mock_' + cmd)
        for cmd in ('ioreg', 'lsof'):
            source = source.replace('/usr/sbin/' + cmd, 'mock_' + cmd)
        source = source.replace('kill -', 'mock_kill -')
        source = source.replace("<<'USER_SCRIPT'\n", "<<'USER_SCRIPT'\n" + STUBS)
        source = STUBS + source.replace('/bin/sleep 0.1', ':')
        with tempfile.TemporaryDirectory() as tmp:
            (Path(tmp) / phase).write_text(source)
            result = subprocess.run(
                ['/bin/sh', phase, 'ThreeBody.pkg', '/', volume],
                cwd=tmp, env={'FILES': FILES, **env},
                check=True, text=True, capture_output=True, timeout=5)
            if env.get('CHANGE') == 'survivor':
                self.assertIn('still running', result.stderr)
            else:
                self.assertEqual(result.stderr, '')
            return result.stdout.strip()

    def test_only_matching_user_host_exits(self):
        self.assertEqual(self.simulate(), '-TERM 12345')
        self.assertEqual(self.simulate(RUN_AS='501'), '-TERM 12345')
        self.assertEqual(self.simulate(CHANGE='multiple'), '-TERM 12345')

    def test_reinstall_does_not_require_an_old_file_on_disk(self):
        self.assertEqual(self.simulate(DISK=''), '-TERM 12345')
        self.assertEqual(self.simulate(CHANGE='survivor'), '-TERM 12345')

    def test_mapped_resources_do_not_count_as_another_saver(self):
        resources = 'n/Library/Screen Savers/ThreeBody.saver/Contents/Resources/'
        files = FILES + '\nftxt\n' + resources + 'ThreeBody.metallib'
        self.assertEqual(self.simulate(FILES=files), '-TERM 12345')
        self.assertEqual(self.simulate(phase='postinstall', FILES=files,
                                       DISK='0x100000f:1152921500312611997'), '-TERM 12345')
        self.assertEqual(self.simulate(phase='postinstall', FILES=files,
                                       DISK='0x100000f:1152921500312611996'), '')

    def test_postinstall_only_signals_a_proven_stale_mapping(self):
        current = '0x100000F:1152921500312611996'
        other = '0x100000F:1152921500312611997'
        self.assertEqual(self.simulate(phase='postinstall', DISK=other), '-TERM 12345')
        for disk, files in [(current, FILES), ('', FILES), ('unknown', FILES),
                            (other, FILES.replace('i1152921500312611996', '')),
                            (other, FILES.replace('D0x100000f', '')),
                            (other, FILES + '\nn/Other.saver/Contents/MacOS/Other')]:
            with self.subTest(disk=disk, files=files):
                self.assertEqual(self.simulate(phase='postinstall', DISK=disk, FILES=files), '')

    def test_skip_when_not_safe(self):
        for scenario in (
            dict(volume='/Volumes/Other'), dict(OWNER='0'),
            dict(DROP_TO='0'), dict(RUN_AS='502'), dict(LOCKED='true'),
            dict(LOCKED='unknown'), dict(BUSY='0'), dict(BUSY='2'),
            dict(CHANGE='lock'), dict(CHANGE='exit'),
            dict(FILES='n' + HOST), dict(FILES='n' + SAVER), dict(LSOF_ERROR='1'),
            dict(FILES=FILES + '\nn/Library/Screen Savers/Other.saver/Contents/MacOS/Other'),
            dict(FILES=FILES.replace('n/Library/', 'n/Users/test/Library/')),
        ):
            with self.subTest(scenario=scenario):
                self.assertEqual(self.simulate(**scenario), '')


if __name__ == '__main__':
    unittest.main()
