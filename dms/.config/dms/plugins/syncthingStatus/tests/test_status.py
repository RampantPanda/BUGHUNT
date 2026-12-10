import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location('syncthing_status', Path(__file__).parents[1] / 'status.py')
status = importlib.util.module_from_spec(spec)
spec.loader.exec_module(status)


class StatusTests(unittest.TestCase):
    def collect(self, folder=None, db=None, completion=None, connections=None):
        replies = {
            'config/folders': [dict(id='music', label='Music', devices=[{'deviceID': 'peer'}], **(folder or {}))],
            'system/connections': {'connections': connections if connections is not None else {'peer': {'connected': True}}, 'total': {}},
            'db/status': dict(state='idle', needTotalItems=0, needBytes=0, pullErrors=0, **(db or {})),
            'db/completion': completion or {},
        }
        return status.collect(lambda endpoint, **params: replies[endpoint])

    def test_idle_with_connected_peer(self):
        result = self.collect()
        self.assertEqual(result['state'], 'idle')
        self.assertEqual(result['connected'], 1)

    def test_remote_backlog_is_syncing(self):
        result = self.collect(completion={'needItems': 4, 'needBytes': 4096})
        self.assertEqual(result['state'], 'syncing')
        self.assertEqual(result['folders'][0]['remoteItems'], 4)

    def test_paused_peer_is_not_reported_as_syncing(self):
        result = self.collect(completion={'remoteState': 'paused', 'needItems': 4})
        self.assertEqual(result['state'], 'paused')

    def test_unaccepted_remote_folder_is_error(self):
        result = self.collect(completion={'remoteState': 'notSharing'})
        self.assertEqual(result['state'], 'error')

    def test_local_pending_deletions_are_not_up_to_date(self):
        row = dict(name='Music', state='idle', needItems=1, remoteItems=0, errors=0)
        self.assertEqual(status.summarize([row], {})['state'], 'pending')

    def test_disconnected_is_not_up_to_date(self):
        self.assertEqual(self.collect(connections={'peer': {'connected': False}})['state'], 'disconnected')

    def test_paused_folder_is_not_polled(self):
        def get(endpoint, **params):
            raise AssertionError('Paused folders must not be queried')
        row = status.folder_status({'id': 'music', 'paused': True}, {}, get)
        self.assertEqual(status.summarize([row], {})['state'], 'paused')

    def test_folder_api_failure_is_error(self):
        def get(endpoint, **params):
            raise status.StatusError('API unavailable')
        row = status.folder_status({'id': 'music'}, {}, get)
        self.assertEqual(status.summarize([row], {})['state'], 'error')
        self.assertEqual(row['message'], 'API unavailable')

    def test_scanning_and_error_priority(self):
        row = dict(state='scanning', needItems=0, remoteItems=0, errors=0)
        self.assertEqual(status.summarize([row], {})['state'], 'scanning')
        row['errors'] = 1
        self.assertEqual(status.summarize([row], {})['state'], 'error')

    def test_auto_discovery_and_wildcard_address(self):
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / 'syncthing/config.xml'
            path.parent.mkdir()
            path.write_text('<configuration><gui enabled="true" tls="false"><address>0.0.0.0:8384</address><apikey>test-key</apikey></gui></configuration>')
            with patch.dict('os.environ', XDG_STATE_HOME=d):
                self.assertEqual(status.config_path(), path)
            url, key, context = status.connection(path)
            self.assertEqual(url, 'http://127.0.0.1:8384')
            self.assertEqual(key, 'test-key')

    def test_redirect_is_blocked(self):
        with self.assertRaises(status.StatusError):
            status.NoRedirect().redirect_request(None, None, 302, '', {}, 'https://other.invalid')


if __name__ == '__main__':
    unittest.main()
