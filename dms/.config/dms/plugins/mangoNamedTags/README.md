# Mango Named Tags for Dux Modular Shell (DMS)

Version 0.3.0. A local bar widget for MangoWM using DMS's native MangoService
for event-driven tag state and normal tag switching. Target: DMS 2.x; the
native MangoService in DMS 1.6 may also work, but is not tested.

No modification to DMS core files, Mango configuration, keybindings or
theme files. No polling, extra service, or network access.

## Install (new installation)

From the directory containing the downloaded ZIP:

    mkdir -p ~/.config/dms/plugins
    unzip -n mango-named-tags.zip -d ~/.config/dms/plugins

For legacy DMS 1.6 use ~/.config/DankMaterialShell/plugins instead.

In DMS Settings > Plugins, scan for plugins and enable Mango Named Tags.
Then add it to the bar in the bar layout settings. Remove the original
Workspaces widget only after the new one works.

## Upgrade from earlier versions

The plugin ID and all existing settings keys are unchanged. Back up the old plugin outside of the plugins directory, then
extract the new archive over the old one:

    mkdir -p ~/.local/state/dms
    cp -a ~/.config/dms/plugins/mangoNamedTags ~/.local/state/dms/mangoNamedTags-backup-$(date +%Y%m%d-%H%M%S)
    unzip -o mango-named-tags.zip -d ~/.config/dms/plugins
    dms ipc call plugins reload mangoNamedTags

If the plugin loader retains the old manifest, rescan and restart DMS. The
new version requires process permission for explicit cross-monitor clicks.

If you manage the plugin with Stow, extract the archive into the appropriate
dotfiles source instead of overwriting your managed links.

## Settings

- Tag labels: comma-separated, in order, starting with tag 1.
  E.g. TERM, WEB, CODE, MAIL, CHAT. An empty entry falls back to the tag
  number without shifting subsequent labels. An entirely blank field uses
  numeric labels for all available tags.
- Hide empty tags: display active, occupied and urgent tags only.
- Show all available tags: include unoccupied tags even beyond the supplied
  labels. Hide empty tags takes priority.
- Follow focused monitor: show the currently focused monitor's tag state
  instead of that of the monitor on which the widget is placed.

Use Unicode/Nerd Font glyphs if the configured bar font contains them.
Labels are displayed as plain text. Long names are shortened to fit the
button; use short names or glyphs on vertical bars.

## Appearance settings (new in 0.3.0)

Open the Mango Named Tags plugin settings panel to adjust:

- Active tag style: solid (default), outline, underline, or text only.
- Corner radius, tag spacing, horizontal padding, border width.
- Empty tag text opacity (100% by default).
- Font family and font size (blank family and size 0 inherit DMS).
- Optional primary, surface and secondary color overrides (#RRGGBB).
  Blank or invalid overrides use the current DMS theme. Leave all three
  blank to follow Matugen automatically.

The colors are live bindings to DMS's Theme singleton, not copies of
generated Matugen files. The default solid style gives:

| State | Background | Text | Border |
| --- | --- | --- | --- |
| Active | Primary | Surface | Surface |
| Occupied, inactive | Surface | Primary | Primary |
| Empty | Surface | Secondary | None |

Urgent tags use the theme error color for their border and, when
inactive, their text. Active urgent tags retain contrast with surface
text on a primary background. For alternative active styles, the
occupied and empty styles are unchanged.

## Changes in 0.2.1

Fixed incorrect active highlighting caused by mixing raw Mango IPC tag
numbers with DMS's normalized zero-based IDs. Per-tag state is now the
source of truth, including legacy active-and-urgent tags. Layout and
settings are unchanged.

## Controls and appearance

- Left-click selects a tag.
- Right-click toggles a tag in the current view.
- Appearance follows the DMS palette unless an explicit color override
  is configured. See Appearance settings above.
- Both bar orientations use the same reusable tag button, scaled to the
  host's bar thickness and text size.
- Up to 31 tags are supported. Only actual tags reported by MangoService
  are switch targets; beyond configured labels they use numbers.

The model uses stable tag slots: changing occupied/active state updates
existing delegates instead of recreating every button. With hidden empty
tags enabled, the visible layout can still change as occupancy changes.

## Multi-monitor behavior

Focused-monitor clicks use the existing DMS MangoService. Since older
versions of its switching methods act on the *focused* monitor regardless
of the supplied output argument, clicks targeting another monitor use
Mango's documented mmsg dispatch viewcrossmon command instead.

A cross-monitor right-click computes the desired view from the most recent
reported tag state, so it requires current tag state and support for
multi-tag masks in viewcrossmon. It is not an atomic toggle. Unavailable
state, invalid targets, and removing the last visible tag are ignored.
If using an older Mango build that cannot handle this mask, focus that
monitor before right-clicking, or enable Follow focused monitor.

Mango's viewcrossmon command may also focus the target output depending on
the installed Mango version. No commands are sent through a shell.

## Reload / debug

    dms ipc call plugins reload mangoNamedTags
    journalctl --user -u dms.service -n 100 --no-pager

If the widget fails, restore the original Workspaces widget and check the
installed Mango/DMS versions, plus the native service:

    dms --version
    mmsg --help
    find /usr/share ~/.config -name MangoService.qml -print 2>/dev/null

## Rollback

Disable or remove Mango Named Tags from the bar, then restore the original
Workspaces widget. To roll back the upgrade, move the new plugin directory
out of the plugins directory and copy your backup back to its original
location. Rescan/reload DMS. No core DMS files were changed.

## Validation

The manifest and archive contents were validated. All 22 Node tests passed: 7
style tests and 15 tag-model regression tests, including active+urgent, empty labels, sparse
and invalid tag inventories, monitor targeting, mask construction, and
last-active-tag protection. Run them with Node 18 or later:

    node --test tests/*.test.cjs

The QML was reviewed against DMS's documented widget API and available
MangoService source, but no working QML linter or live Mango/DMS session
was available. Runtime integration and visual appearance remain unverified.

References:
- https://duxlabs.dev/docs/dms/plugin-development
- https://mangowm.github.io/docs/bindings/keys/
