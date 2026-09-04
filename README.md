# Halo Bluetooth

An Omarchy shell plugin that replaces the stock Bluetooth panel with a live sonar hero, per-device battery arcs, and device-type glyphs.

![status](https://img.shields.io/badge/omarchy-plugin-blue) ![license](https://img.shields.io/badge/license-MIT-green)

## What it does differently

Stock draws one fixed Bluetooth rune on every row and renders battery as the string `85%` on a second line. Halo Bluetooth:

- **Sonar hero.** Rings ping outward while the adapter is discovering, slow to an idle breath when it is merely powered, and collapse to a drained, slashed rune when Bluetooth is off. One orbiting pip per connected device.
- **Battery halos.** Charge is drawn as an arc around each device icon and encoded twice — sweep *and* hue (red → amber → green) — so a low cell is obvious peripherally. Below 20% the glow throbs.
- **Device-type glyphs.** Headphones, earbuds, mouse, keyboard, phone, watch, TV, speaker, gamepad and more, chosen from the device's freedesktop icon name.
- **A status line that holds still.** Stock rotated eight joke phrases ("Untangling wires", "Streaming vikings") through the subtitle every 2.8 seconds. This reports the connected device count instead, and only redraws when that count changes.

Everything else — keyboard navigation, connect/disconnect/forget, the adapter toggle, discovery lifecycle — is stock behaviour, deliberately preserved.

## Install

```bash
omarchy plugin add https://github.com/nixfred/omarchy-halo-bluetooth --enable
```

Then disable the stock panel (or let the clone flow swap it) so both do not claim the bar slot.

## Performance notes

Two rules this plugin follows, learned the hard way:

1. **`Canvas.requestPaint()` is for data changes, never for animation.** Driving a repaint from a per-frame value inside a `ListView` delegate makes every row re-rasterise ~60×/sec on a threaded render target. That flickers, and it cost ~35% of a core. All motion here is scene-graph animation (`opacity`, `scale`, `rotation`) which the compositor interpolates without rasterising anything.
2. **Rows carry primitives only.** `Model.deviceRow()` projects the BlueZ device into a plain object. Holding the live `BluetoothDevice` QObject in model data lets discovery churn destroy it while a delegate is still incubating, which segfaults quickshell.

## API reality

Quickshell's `BluetoothDevice` exposes `address, name, deviceName, icon, state, connected, paired, bonded, pairing, trusted, blocked, wakeAllowed, batteryAvailable, battery, adapter, dbusPath`.

There is **no RSSI and no device-class integer**, so signal-strength bars are not possible and all type detection rides on the `icon` string.

`batteryAvailable` reflects whether BlueZ publishes a `Battery1` interface. Most Bluetooth peripherals that advertise Battery Service `0x180f` will populate it; Apple devices generally will not, since their battery data rides a proprietary protocol. For AirPods, pair this with a librepods-based plugin rather than expecting a ring here.

## Glyphs

`Glyphs.js` is **generated**, not hand-written. Nerd Font codepoints were originally typed by hand and every wrong one still *existed* in the font — so a presence check passed while the panel drew `md-border_inside` for AirPods and `md-voicemail` for a mouse. The table is now produced by resolving Material Design glyph *names* out of the font:

```bash
uv run --with fonttools python3 -c "
from fontTools.ttLib import TTFont
f = TTFont('/usr/share/fonts/TTF/JetBrainsMonoNerdFont-Regular.ttf')
cm = {}
for t in f['cmap'].tables: cm.update(t.cmap)
rev = {}
for cp, n in cm.items(): rev.setdefault(n, cp)
print(hex(rev['md-headphones']))
"
```

If you edit that table, resolve by name and let a `KeyError` fail loudly. Do not type codepoints.

## Files

| File | Role |
|---|---|
| `Panel.qml` | Panel logic, cursor model, discovery lifecycle (stock lineage) |
| `SonarField.qml` | Hero: scene-graph ping rings, orbiting pips, static rune Canvas |
| `BatteryHalo.qml` | Per-device battery arc + breathing glow + type glyph |
| `Glyphs.js` | Generated icon-name → glyph table, battery hue ramp |
| `Model.js` | Primitives-only device projection (stock, plus `icon`) |

## Credits

Cloned from and built on Omarchy's stock `omarchy.bluetooth` panel by [DHH / Omarchy](https://omarchy.org). MIT licensed.
