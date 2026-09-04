// Device-class visuals for the Halo bluetooth panel.
//
// BlueZ hands Quickshell a freedesktop icon name on every device (the `icon`
// property), which is the only type hint the API exposes — there is no RSSI and
// no device-class integer to read. Everything type-aware in this panel is
// therefore derived from that string, with the device's own name used only as a
// fallback for adapters that report a bare "audio-card" for anything that plays
// sound.
//
// GENERATED against JetBrainsMonoNerdFont-Regular.ttf by resolving Material
// Design glyph NAMES to codepoints. Hand-typing these is how the first cut
// shipped md-border_inside for AirPods, md-voicemail for a mouse and
// md-play_circle for a keyboard: every one of those codepoints existed in the
// font, so presence checks passed while the panel drew nonsense. If you edit
// this table, resolve by name and re-verify — do not type codepoints.

var FALLBACK = "󰂯" // md-bluetooth U+F00AF

// Ordered: the first entry whose key appears in the icon name wins, so
// "audio-headset" resolves to the headset glyph and not the generic audio one.
var BY_ICON = [
  ["headset",       "󰋎"], // md-headset U+F02CE
  ["headphone",     "󰋋"], // md-headphones U+F02CB
  ["earbud",        "󱡏"], // md-earbuds U+F184F
  ["speaker",       "󰓃"], // md-speaker U+F04C3
  ["audio-card",    "󰓃"], // md-speaker U+F04C3
  ["mouse",         "󰍽"], // md-mouse U+F037D
  ["keyboard",      "󰌌"], // md-keyboard U+F030C
  ["gaming",        "󰊴"], // md-google_controller U+F02B4
  ["joypad",        "󰊴"], // md-google_controller U+F02B4
  ["tablet",        "󰓶"], // md-tablet U+F04F6
  ["phone",         "󰄜"], // md-cellphone U+F011C
  ["watch",         "󰖉"], // md-watch U+F0589
  ["laptop",        "󰌢"], // md-laptop U+F0322
  ["computer",      "󰇄"], // md-desktop_mac U+F01C4
  ["display",       "󰍹"], // md-monitor U+F0379
  ["video",         "󰔂"], // md-television U+F0502
  ["tv",            "󰔂"], // md-television U+F0502
  ["printer",       "󰐪"], // md-printer U+F042A
  ["camera",        "󰄀"], // md-camera U+F0100
  ["scanner",       "󰚫"], // md-scanner U+F06AB
  ["network",       "󰑩"], // md-router_wireless U+F0469
]

// Name-based rescue for the very common case of an adapter reporting a generic
// icon for earbuds. Only consulted when the icon lookup produced the fallback.
var BY_NAME = [
  ["airpod",        "󱡏"], // md-earbuds U+F184F
  ["buds",          "󱡏"], // md-earbuds U+F184F
  ["earbud",        "󱡏"], // md-earbuds U+F184F
  ["headphone",     "󰋋"], // md-headphones U+F02CB
  ["headset",       "󰋎"], // md-headset U+F02CE
  ["soundbar",      "󰓃"], // md-speaker U+F04C3
  ["speaker",       "󰓃"], // md-speaker U+F04C3
  ["mouse",         "󰍽"], // md-mouse U+F037D
  ["keyboard",      "󰌌"], // md-keyboard U+F030C
  ["keys",          "󰌌"], // md-keyboard U+F030C
  ["controller",    "󰊴"], // md-google_controller U+F02B4
  ["watch",         "󰖉"], // md-watch U+F0589
  ["iphone",        "󰄜"], // md-cellphone U+F011C
  ["pixel",         "󰄜"], // md-cellphone U+F011C
  ["galaxy",        "󰄜"], // md-cellphone U+F011C
  ["tv",            "󰔂"], // md-television U+F0502
]

function glyphFor(iconName, deviceName) {
  var icon = String(iconName || "").toLowerCase()
  for (var i = 0; i < BY_ICON.length; i++) {
    if (icon.indexOf(BY_ICON[i][0]) !== -1) return BY_ICON[i][1]
  }

  var name = String(deviceName || "").toLowerCase()
  for (var j = 0; j < BY_NAME.length; j++) {
    if (name.indexOf(BY_NAME[j][0]) !== -1) return BY_NAME[j][1]
  }

  return FALLBACK
}

// Battery colour ramp. Kept as a pure function of the 0..1 level so both the
// halo ring and the caption can agree without passing colours around.
// Returns a hue the caller feeds to Qt.hsla, not a colour object, so this file
// stays free of QML types and remains unit-testable.
function batteryHue(level) {
  var v = Math.max(0, Math.min(1, level))
  // 0.0 -> red (0), 0.5 -> amber (~0.11), 1.0 -> green (~0.34)
  if (v <= 0.5) return 0.0 + (v / 0.5) * 0.11
  return 0.11 + ((v - 0.5) / 0.5) * 0.23
}

function isCritical(level, available) {
  return !!available && level > 0 && level <= 0.20
}

if (typeof module !== "undefined") {
  module.exports = {
    glyphFor: glyphFor,
    batteryHue: batteryHue,
    isCritical: isCritical,
    FALLBACK: FALLBACK
  }
}
