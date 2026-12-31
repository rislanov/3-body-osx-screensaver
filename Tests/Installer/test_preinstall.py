"""Run the PKG hook with simulated macOS processes. Never send a real signal."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
HOST = '/System/Library/Frameworks/ScreenSaver.framework/PlugIns/legacyScreenSaver.appex/Contents/MacOS/legacyScreenSaver'
SAVER = '/Library/Screen Savers/ThreeBody.saver/Contents/MacOS/ThreeBody'
FILES = f'n{HOST}\nn{SAVER}'

# Stand in for the console user and read-only system probes, including the
# transition out of Installer's privileged context. Leave matching logic intact.
STUBS = r"""
mock_stat() { echo "${OWNER:-501}"; }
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
  if [ "$*" = '-nP -a -u 501 -p 67890 -d txt -Fn' ]; then
    echo "$FILES"
    echo 'n/Library/Screen Savers/Other.saver/Contents/MacOS/Other'
    return 0
  fi
  [ "$*" = '-nP -a -u 501 -p 12345 -d txt -Fn' ] || return 2
  printf '%s\n' "$FILES"
  return "${LSOF_ERROR:-0}"
}
mock_kill() {
  [ "$1" != -0 ] || return 1
  echo "$*"
}
"""


class PreinstallTests(unittest.TestCase):
    def simulate(self, volume='/', installed=True, **env):
        source = (ROOT / 'script/installer/preinstall').read_text()
        for cmd in ('stat', 'id', 'sudo', 'plutil', 'pgrep'):
            source = source.replace('/usr/bin/' + cmd, 'mock_' + cmd)
        for cmd in ('ioreg', 'lsof'):
            source = source.replace('/usr/sbin/' + cmd, 'mock_' + cmd)
        source = source.replace('kill -', 'mock_kill -')
        source = source.replace("<<'USER_SCRIPT'\n", "<<'USER_SCRIPT'\n" + STUBS)
        source = STUBS + source.replace("-f '" + SAVER + "'", "-f ./installed")
        with tempfile.TemporaryDirectory() as tmp:
            if installed:
                (Path(tmp) / 'installed').touch()
            result = subprocess.run(
                ['/bin/sh', '-s', '--', 'ThreeBody.pkg', '/', volume],
                input=source, cwd=tmp, env={'FILES': FILES, **env},
                check=True, text=True, capture_output=True, timeout=5)
            self.assertEqual(result.stderr, '')
            return result.stdout.strip()

    def test_only_matching_user_host_exits(self):
        self.assertEqual(self.simulate(), '-TERM 12345')
        self.assertEqual(self.simulate(RUN_AS='501'), '-TERM 12345')
        self.assertEqual(self.simulate(CHANGE='multiple'), '-TERM 12345')

    def test_skip_when_not_safe(self):
        for scenario in (
            dict(installed=False), dict(volume='/Volumes/Other'), dict(OWNER='0'),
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
