import os
from pathlib import Path
import subprocess
import tempfile
import time
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / 'bin/.local/share/bin/rmpc-play-playlist'


class PlaylistLauncherTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.bin = self.root / 'bin'
        self.bin.mkdir()
        self.log = self.root / 'calls'
        self.env = dict(os.environ, PATH=f'{self.bin}:{os.environ["PATH"]}',
                        XDG_RUNTIME_DIR=str(self.root), TEST_LOG=str(self.log))
        track = self.root / 'song.mp3'
        track.touch()
        self.playlist = self.root / 'playlist.m3u8'
        self.playlist.write_text(f'{track}\n')
        self.mock('rmpc', 'echo "rmpc $*" >> "$TEST_LOG"')
        self.mock('pgrep', 'exit 1')
        self.mock('mmsg', 'exit 1')
        self.mock('kitty', 'echo kitty >> "$TEST_LOG"\nsleep 1')
        self.mock('notify-send', 'exit 0')

    def mock(self, name, body):
        p = self.bin / name
        p.write_text('#!/bin/sh\n' + body + '\n')
        p.chmod(0o755)

    def start(self):
        return subprocess.Popen([str(SCRIPT), str(self.playlist)], env=self.env,
                                stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)

    def test_overlapping_launches_open_one_window_and_serialize_queue(self):
        first = self.start()
        try:
            deadline = time.monotonic() + 5
            while not self.log.exists() or 'kitty' not in self.log.read_text():
                self.assertLess(time.monotonic(), deadline)
                time.sleep(0.01)
            second = self.start()
            self.assertEqual(second.wait(timeout=5), 0)
            second.stderr.close()
            self.assertEqual(first.wait(timeout=5), 0)
        finally:
            if first.poll() is None:
                first.kill()
                first.wait()
            first.stderr.close()
        calls = self.log.read_text().splitlines()
        self.assertEqual(calls.count('kitty'), 1)
        commands = [s for s in calls if s.startswith('rmpc')]
        expected = ['rmpc clear', f'rmpc add -- {self.root}/song.mp3',
                    'rmpc random on', 'rmpc play 0', 'rmpc next']
        self.assertEqual(commands, expected * 2)
        # Closing the first window releases the lock for a future launch.
        third = self.start()
        self.assertEqual(third.wait(timeout=5), 0)
        third.stderr.close()
        self.assertEqual(self.log.read_text().splitlines().count('kitty'), 2)

    def test_existing_process_does_not_open_window(self):
        self.mock('pgrep', 'exit 0')
        result = subprocess.run([str(SCRIPT), str(self.playlist)], env=self.env,
                                capture_output=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn('kitty', self.log.read_text())

    def test_missing_track_leaves_queue_untouched(self):
        self.playlist.write_text('/missing/music/file.mp3\n')
        result = subprocess.run([str(SCRIPT), str(self.playlist)], env=self.env,
                                capture_output=True)
        self.assertEqual(result.returncode, 1)
        self.assertFalse(self.log.exists())


if __name__ == '__main__':
    unittest.main()
