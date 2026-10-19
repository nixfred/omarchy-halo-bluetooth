import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Glyphs.js" as Glyphs

// A device's type glyph wrapped in a battery arc.
//
// Stock rendered battery as the string "85%" on the row's second line. This
// puts the same number where the eye already is — on the icon — and encodes it
// twice (sweep + hue) so a low cell is obvious peripherally.
//
// FLICKER NOTE — the reason this is split into two Canvases:
// The first cut drove the breathing glow by binding a per-frame `pulse` value
// to requestPaint(). Every connected row then cleared and re-rasterised its
// Canvas ~60x/sec on a threaded (Cooperative) render target, and the texture
// swaps showed up as visible flicker on the device icons. Canvas repaints are
// now driven ONLY by data changes; all motion is scene-graph opacity animation,
// which the compositor interpolates without re-rasterising anything.
//
// When the device reports no battery (batteryAvailable false, which is most
// non-Apple peripherals) the arc is simply not drawn and this degrades to a
// plain glyph. No placeholder ring, because a full-looking grey circle on a
// device with unknown charge reads as "full" at a glance.
Item {
  id: root

  property real level: 0            // 0..1, BlueZ battery
  property bool available: false    // batteryAvailable
  property bool connected: false
  property string iconName: ""      // freedesktop icon from BlueZ
  property string deviceName: ""
  property color accent: Commons.Color.accent
  property color foreground: Commons.Color.popups.text
  property string fontFamily: Style.font.family

  readonly property string glyph: Glyphs.glyphFor(iconName, deviceName)
  readonly property bool critical: Glyphs.isCritical(level, available)

  // Ease the arc so a device reporting a new level sweeps rather than jumps.
  // This DOES repaint, but only while a real value is in transit, not forever.
  property real shownLevel: Math.max(0, Math.min(1, level))
  Behavior on shownLevel {
    NumberAnimation { duration: 520; easing.type: Easing.OutCubic }
  }

  readonly property color batteryColor:
    Qt.hsla(Glyphs.batteryHue(shownLevel), 0.62, 0.56, 1.0)

  implicitWidth: Style.space(38)
  implicitHeight: Style.space(38)

  // ---- Breathing glow -------------------------------------------------
  // Painted once per colour/size change; only its opacity animates. A
  // connected device breathes slowly; a nearly-flat cell throbs faster and
  // redder so it catches the eye without any text.
  Canvas {
    id: glow
    anchors.fill: parent
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Cooperative
    visible: root.connected || root.critical

    // Colour is a plain binding, so a theme change repaints exactly once.
    property color glowColor: root.critical ? root.batteryColor : root.accent
    onGlowColorChanged: requestPaint()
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

      var g = ctx.createRadialGradient(cx, cy, radius * 0.55, cx, cy, radius * 1.45)
      g.addColorStop(0, Util.alpha(glowColor, 0.34).toString())
      g.addColorStop(1, Util.alpha(glowColor, 0).toString())
      ctx.fillStyle = g
      ctx.fillRect(0, 0, w, h)
    }

    // Scene-graph opacity animation: no repaint, no texture churn, no flicker.
    SequentialAnimation on opacity {
      running: glow.visible
      loops: Animation.Infinite
      NumberAnimation {
        to: root.critical ? 1.0 : 0.85
        duration: root.critical ? 520 : 1900
        easing.type: Easing.InOutSine
      }
      NumberAnimation {
        to: root.critical ? 0.30 : 0.55
        duration: root.critical ? 520 : 1900
        easing.type: Easing.InOutSine
      }
    }
  }

  // ---- Battery arc ----------------------------------------------------
  // Repaints only when the level, availability or palette actually changes.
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

      if (!root.available) return

      // Track: the unfilled remainder, kept very low contrast.
      ctx.beginPath()
      ctx.arc(cx, cy, radius, 0, Math.PI * 2)
      ctx.lineWidth = 2.6
      ctx.strokeStyle = Util.alpha(root.foreground, 0.14).toString()
      ctx.stroke()

      var sweep = Math.PI * 2 * root.shownLevel
      if (sweep <= 0.001) return

      ctx.save()
      ctx.shadowColor = Util.alpha(root.batteryColor, 0.45).toString()
      ctx.shadowBlur = 5
      ctx.beginPath()
      ctx.arc(cx, cy, radius, -Math.PI / 2, -Math.PI / 2 + sweep)
      ctx.lineWidth = 3.0
      ctx.lineCap = "round"
      ctx.strokeStyle = root.batteryColor.toString()
      ctx.stroke()
      ctx.restore()
    }
  }

  // Data-driven repaints only — never per frame.
  onShownLevelChanged: ring.requestPaint()
  onAvailableChanged: ring.requestPaint()
  onForegroundChanged: ring.requestPaint()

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
