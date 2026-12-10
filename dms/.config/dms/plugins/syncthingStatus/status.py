#!/usr/bin/env python3
"""Read-only Syncthing status. Credentials never leave this process's memory."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import ssl
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET


class StatusError(Exception):
    pass


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        # Never forward the API key to a redirected host.
        raise StatusError('API redirects are not supported. Check the GUI address.')


def config_path(override=''):
    if override:
        return Path(override).expanduser()
    home = Path.home()
    candidates = [Path(os.environ.get('XDG_STATE_HOME', home / '.local/state')) / 'syncthing/config.xml',
                  Path(os.environ.get('XDG_CONFIG_HOME', home / '.config')) / 'syncthing/config.xml']
    for path in candidates:
        if path.is_file():
            return path
    raise StatusError('Syncthing config.xml was not found. Set its path in plugin settings.')


def connection(path):
    try:
        gui = ET.parse(path).getroot().find('gui')
    except (OSError, ET.ParseError):
        raise StatusError('Cannot read Syncthing config.xml. Check the configured path.') from None
    if gui is None or gui.get('enabled', 'true') == 'false':
        raise StatusError('The Syncthing GUI/API is disabled.')
    key = gui.findtext('apikey', '').strip()
    if not key:
        raise StatusError('No Syncthing API key is configured.')
    address = gui.findtext('address', '127.0.0.1:8384').strip()
    parsed = urllib.parse.urlsplit('//' + address)
    host = parsed.hostname
    if not host or '/' in address or parsed.username:
        raise StatusError('This plugin requires a TCP GUI address in config.xml.')
    if host in ('0.0.0.0', '::'):
        host = '127.0.0.1' if host == '0.0.0.0' else '::1'
    host = '[' + host + ']' if ':' in host else host
    tls = gui.get('tls', 'false') == 'true'
    url = f'{"https" if tls else "http"}://{host}:{parsed.port or 8384}'
    context = ssl.create_default_context()
    cert = path.parent / 'https-cert.pem'
    if tls and cert.is_file():
        # Syncthing's generated GUI certificate commonly has no matching SAN.
        # Trust the local GUI certificate instead; certificate verification stays on.
        context = ssl.create_default_context(cafile=str(cert))
        context.check_hostname = False
    return url, key, context


def client(url, key, context):
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect(),
                                        urllib.request.HTTPSHandler(context=context))

    def get(endpoint, **params):
        query = '?' + urllib.parse.urlencode(params) if params else ''
        req = urllib.request.Request(url + '/rest/' + endpoint + query,
                                     headers={'X-API-Key': key, 'Accept': 'application/json'})
        try:
            with opener.open(req, timeout=4) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            if error.code in (401, 403):
                raise StatusError('API authentication failed. Check the local Syncthing config.') from None
            raise StatusError(f'Syncthing API returned HTTP {error.code}.') from None
        except (urllib.error.URLError, TimeoutError, OSError):
            raise StatusError('Syncthing is unreachable. Check that the service and GUI/API are running.') from None
        except (ValueError, UnicodeError):
            raise StatusError('Syncthing returned an invalid API response.') from None
    return get


def folder_status(folder, connections, get):
    row = {'name': folder.get('label') or folder['id'], 'id': folder['id'],
           'state': 'paused', 'needItems': 0, 'needBytes': 0, 'remoteItems': 0,
           'remoteBytes': 0, 'remotePaused': 0, 'errors': 0}
    if folder.get('paused'):
        return row
    try:
        status = get('db/status', folder=folder['id'])
        row.update(state=status.get('state', 'unknown'),
                   needItems=status.get('needTotalItems', status.get('needFiles', 0)),
                   needBytes=status.get('needBytes', 0), errors=status.get('pullErrors', 0))
        if status.get('error') or status.get('invalid') or row['state'] == 'error':
            row['errors'] = max(1, row['errors'])
        for device in folder.get('devices', []):
            device_id = device.get('deviceID', '')
            if not connections.get(device_id, {}).get('connected'):
                continue
            completion = get('db/completion', folder=folder['id'], device=device_id)
            if completion.get('remoteState') == 'paused':
                row['remotePaused'] += 1
                row['message'] = 'A connected peer has paused this folder.'
                continue
            if completion.get('remoteState') == 'notSharing':
                row['errors'] += 1
                row['message'] = 'A connected peer has not accepted this shared folder.'
                continue
            row['remoteItems'] += completion.get('needItems', 0)
            row['remoteBytes'] += completion.get('needBytes', 0)
    except StatusError as error:
        row.update(state='error', errors=max(1, row['errors']), message=str(error))
    return row


def summarize(folders, connections):
    active = [f for f in folders if f['state'] != 'paused']
    devices = list(connections.values())
    connected = sum(bool(d.get('connected')) for d in devices)
    paused = sum(bool(d.get('paused')) for d in devices)
    pending = sum(f['needItems'] + f['remoteItems'] for f in active)
    if any(f['errors'] or f['state'] in ('error', 'unknown') for f in active):
        state, label, icon = 'error', 'Error', 'sync_problem'
    elif any(f['state'] in ('syncing', 'sync-preparing', 'sync-waiting') for f in active) or any(f['remoteItems'] for f in active):
        state, label, icon = 'syncing', 'Syncing', 'sync'
    elif any(f['state'] in ('scanning', 'scan-waiting') for f in active):
        state, label, icon = 'scanning', 'Scanning', 'manage_search'
    elif pending:
        state, label, icon = 'pending', 'Pending', 'sync_problem'
    elif any(f.get('remotePaused') for f in active):
        state, label, icon = 'paused', 'Peer paused', 'pause_circle'
    elif folders and not active:
        state, label, icon = 'paused', 'Paused', 'pause_circle'
    elif not folders:
        state, label, icon = 'empty', 'No folders', 'folder_off'
    elif devices and paused == len(devices):
        state, label, icon = 'paused', 'Devices paused', 'pause_circle'
    elif devices and not connected:
        state, label, icon = 'disconnected', 'Disconnected', 'cloud_off'
    else:
        state, label, icon = 'idle', 'Up to date', 'cloud_done'
    return dict(state=state, label=label, icon=icon, connected=connected,
                devices=len(devices), pausedDevices=paused, pending=pending,
                pausedFolders=len(folders) - len(active))


def collect(get):
    folders = get('config/folders')
    connection_info = get('system/connections')
    connections = connection_info.get('connections', {})
    with ThreadPoolExecutor(max_workers=4) as pool:
        rows = list(pool.map(lambda f: folder_status(f, connections, get), folders))
    result = summarize(rows, connections)
    result.update(folders=rows, timestamp=time.time(),
                  inBytes=connection_info.get('total', {}).get('inBytesTotal', 0),
                  outBytes=connection_info.get('total', {}).get('outBytesTotal', 0),
                  message='Status of this device and currently connected peers. Offline peers may be behind.')
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--config', default='')
    args = parser.parse_args()
    url = ''
    try:
        path = config_path(args.config)
        url, key, context = connection(path)
        result = collect(client(url, key, context))
    except (StatusError, ValueError, TypeError, KeyError, ssl.SSLError) as error:
        # No raw network/XML exceptions: they may contain credentials or server data.
        message = str(error) if isinstance(error, StatusError) else 'Invalid Syncthing configuration or API response.'
        result = dict(state='offline', label='Offline', icon='cloud_off', message=message,
                      folders=[], connected=0, devices=0, pending=0, pausedFolders=0)
    result['url'] = url
    print(json.dumps(result, ensure_ascii=False))


if __name__ == '__main__':
    main()
