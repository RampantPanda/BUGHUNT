# Syncthing Status

A Dux Modular Shell 2.x bar widget showing Syncthing's current state. The
repository configuration enables it on the right side of the main bar with
placement set to **Keep in Bar**, so it stays out of the overflow menu.

- The icon and optional label show up to date, syncing, scanning, pending, paused,
  disconnected, offline, or error states.
- Click for folder status, connected-device counts, pending items/bytes,
  sampled transfer rates, and an **Open web UI** button.
- Right-click or use **Refresh** in the popout to check immediately.
- The bar uses an icon by default to fit beside existing widgets. Plugin settings
  control the label, polling interval (30 seconds by default),
  and an optional `config.xml` path. Vertical bars show the icon only.

“Up to date” covers local folders and currently connected peers. Offline peers
may still need data. Paused folders and devices are counted separately. Transfer
rates are averages between successful polls; the first sample shows zero.
No requests change Syncthing configuration, pause devices, or modify files.

## Installation

Requires DMS 2.x, Python 3 (standard library only), and Syncthing's GUI/API.
Copy this directory into `~/.config/dms/plugins/syncthingStatus`, then run:

```sh
dms ipc call plugin-scan scan
dms ipc call plugins enable syncthingStatus
```

Add **Syncthing Status** in the bar's widget settings. This repository's DMS
package already includes the widget in the main bar and enables the plugin.
The shell can discover and load it without restarting. After editing QML:

```sh
dms ipc call plugins reload syncthingStatus
```

## Connection and credentials

The helper discovers `config.xml` under `$XDG_STATE_HOME/syncthing` (normally
`~/.local/state/syncthing`), then `$XDG_CONFIG_HOME/syncthing` (normally
`~/.config/syncthing`). A custom path can be entered in plugin settings.
The API address, TLS setting, and API key come from that file. Credentials
are never placed in process arguments, emitted in status output, or saved in
plugin settings. HTTP redirects and environment HTTP proxies are disabled.

For HTTPS, a local `https-cert.pem` beside `config.xml` is used as the trust
anchor, accommodating Syncthing's generated certificate without a matching
hostname. Certificate verification remains enabled. Without that file, normal
system certificate and hostname verification applies. TCP GUI addresses are
supported, including a Tailscale address; Unix-domain GUI sockets are not.

Configuration/authentication/network errors produce an offline state with a
message. Per-folder errors remain visible as errors rather than an all-clear.
Requests time out after four seconds; the widget stops a stalled helper after
45 seconds and retries on a later poll. Folder requests use at most four workers.

## Validation

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v
python3 status.py
```

References: [Dux plugin API](https://duxlabs.dev/docs/dms/plugin-development),
[Syncthing folder status](https://docs.syncthing.net/rest/db-status-get.html),
[peer completion](https://docs.syncthing.net/rest/db-completion-get.html), and
[device connections](https://docs.syncthing.net/rest/system-connections-get.html).
