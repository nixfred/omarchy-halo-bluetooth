import QtQuick
import qs.Commons
import "Glyphs.js" as Glyphs

// A device's type glyph wrapped in a battery arc.
//
// Stock rendered battery as the string "85%" on the row's second line. This
// puts the same number where the eye already is — on the icon — and encodes it
// twice (sweep + hue) so a low cell is obvious peripherally.
//
// When the device reports no battery (batteryAvailable false, which is most
// non-Apple peripherals) the ring is simply not drawn and this degrades to a
// plain glyph, same footprint. No placeholder ring, because a full-looking grey
// circle on a device with unknown charge reads as "full" at a glance.
Item {
  id: root

  property real level: 0            // 0..1, BlueZ battery
  property bool available: false    // batteryAvailable
  property bool connected: false
  property string iconName: ""      // freedesktop icon from BlueZ
  property string deviceName: ""
  property real pulse: 0            // 0..1 breathing, driven by the panel clock
  property color accent: Color.accent
  property color foreground: Color.popups.text
  property string fontFamily: Style.font.family

  readonly property string glyph: Glyphs.glyphFor(iconName, deviceName)
  readonly property bool critical: Glyphs.isCritical(level, available)

  // Ease the arc so a device reporting a new level sweeps rather than jumps.
  property real shownLevel: Math.max(0, Math.min(1, level))
  Behavior on shownLevel {
    NumberAnimation { duration: 520; easing.type: Easing.OutCubic }
  }

  readonly property color batteryColor:
    Qt.hsla(Glyphs.batteryHue(shownLevel), 0.62, 0.56, 1.0)

  implicitWidth: Style.space(38)
  implicitHeight: Style.space(38)

  onShownLevelChanged: ring.requestPaint()
  onAvailableChanged: ring.requestPaint()
  onConnectedChanged: ring.requestPaint()
  onPulseChanged: if (critical || connected) ring.requestPaint()
  onAccentChanged: ring.requestPaint()
  onForegroundChanged: ring.requestPaint()

  Canvas {
    id: ring
    anchors.fill: parent
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Cooperative

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()

      var w = width, h = height
      if (w <= 0 || h <= 0) return
      var cx = w / 2, cy = h / 2
      var radius = Math.min(w, h) / 2 - 2.5
      if (radius <= 1) return

      // Connected devices get a faint accent halo so the eye separates them
      // from merely-known ones without relying on the section header.
      if (root.connected) {
        var breath = 0.5 + 0.5 * Math.sin(root.pulse * Math.PI * 2)
        var halo = ctx.createRadialGradient(cx, cy, radius * 0.55, cx, cy, radius * 1.42)
        halo.addColorStop(0, Util.alpha(root.accent, 0.20 + breath * 0.10).toString())
        halo.addColorStop(1, Util.alpha(root.accent, 0).toString())
        ctx.fillStyle = halo
        ctx.fillRect(0, 0, w, h)
      }

      if (!root.available) return

      var startAngle = -Math.PI / 2
      var sweep = Math.PI * 2 * root.shownLevel

      // Track: the unfilled remainder, kept very low contrast.
      ctx.beginPath()
      ctx.arc(cx, cy, radius, 0, Math.PI * 2)
      ctx.lineWidth = 2.6
      ctx.strokeStyle = Util.alpha(root.foreground, 0.14).toString()
      ctx.stroke()

      if (sweep <= 0.001) return

      // Fill: the charge itself. A critical cell pulses its glow so it draws
      // the eye even in peripheral vision.
      var criticalBreath = root.critical
        ? (0.5 + 0.5 * Math.sin(root.pulse * Math.PI * 2))
        : 0

      ctx.save()
      ctx.shadowColor = Util.alpha(root.batteryColor, 0.45 + criticalBreath * 0.45).toString()
      ctx.shadowBlur = 5 + criticalBreath * 7
      ctx.beginPath()
      ctx.arc(cx, cy, radius, startAngle, startAngle + sweep)
      ctx.lineWidth = 3.0
      ctx.lineCap = "round"
      ctx.strokeStyle = root.batteryColor.toString()
      ctx.stroke()
      ctx.restore()
    }
  }

  // The device-type glyph, centred inside the ring.
  Text {
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: root.glyph
    font.family: root.fontFamily
    font.pixelSize: Math.round(Math.min(root.width, root.height) * 0.46)
    color: root.connected ? root.foreground : Util.alpha(root.foreground, 0.62)
    Behavior on color { ColorAnimation { duration: 180 } }
  }
}
