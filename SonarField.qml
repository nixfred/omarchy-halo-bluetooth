import QtQuick
import qs.Commons

// The panel's hero. A sonar dish whose rings advance while the adapter scans,
// idle-breathe while it is merely on, and collapse to a flat dead line when
// Bluetooth is off.
//
// Drawn on a Canvas rather than assembled from Rectangles because the rings
// need per-frame alpha falloff and a radial wash; the equivalent in items would
// be a dozen nested elements with animated opacities fighting each other.
// Same approach — and the same Util.alpha / Color.accent theming — as the
// Sonic Wave OSD, so the two read as one system.
Item {
  id: root

  property real phase: 0          // advances continuously; drives ring travel
  property bool scanning: false   // adapter.discovering
  property bool enabled: true     // adapter powered
  property int deviceCount: 0     // connected devices, drawn as orbiting pips
  property color accent: Color.accent
  property color foreground: Color.popups.text

  // Rings ease in when scanning starts and out when it stops, so toggling
  // discovery never snaps.
  property real intensity: scanning ? 1.0 : (enabled ? 0.34 : 0.0)
  Behavior on intensity {
    NumberAnimation { duration: 420; easing.type: Easing.OutCubic }
  }

  property real deadness: enabled ? 0.0 : 1.0
  Behavior on deadness {
    NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
  }

  onPhaseChanged: field.requestPaint()
  onIntensityChanged: field.requestPaint()
  onDeadnessChanged: field.requestPaint()
  onDeviceCountChanged: field.requestPaint()
  onAccentChanged: field.requestPaint()
  onForegroundChanged: field.requestPaint()

  Canvas {
    id: field
    anchors.fill: parent
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Cooperative

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()

      var w = width
      var h = height
      if (w <= 0 || h <= 0) return

      var cx = h / 2 + 2          // dish sits at the leading edge, vertically centred
      var cy = h / 2
      var maxR = h * 0.52
      var dead = root.deadness
      var live = 1.0 - dead

      // --- Ambient wash -------------------------------------------------
      // A soft accent bloom behind the dish. Fades out entirely when the
      // adapter is off so the hero visibly loses power.
      if (live > 0.01) {
        var wash = ctx.createRadialGradient(cx, cy, 1, cx, cy, maxR * 1.9)
        wash.addColorStop(0, Util.alpha(root.accent, 0.22 * live * (0.5 + root.intensity * 0.5)).toString())
        wash.addColorStop(1, Util.alpha(root.accent, 0).toString())
        ctx.fillStyle = wash
        ctx.fillRect(0, 0, Math.min(w, maxR * 3.4), h)
      }

      // --- Travelling sonar rings --------------------------------------
      // Three rings offset by a third of a cycle each. Radius is a function of
      // fractional phase so a ring is born at the dish and dies at maxR, with
      // alpha tapering across its life.
      if (live > 0.01 && root.intensity > 0.01) {
        var ringCount = 3
        for (var r = 0; r < ringCount; r++) {
          var t = (root.phase / (Math.PI * 2) + r / ringCount) % 1.0
          var radius = maxR * (0.30 + t * 1.35)
          // Fade in over the first 15%, out over the last 45%.
          var fade = Math.min(1, t / 0.15) * Math.max(0, 1 - Math.max(0, t - 0.55) / 0.45)
          var a = 0.42 * fade * root.intensity * live
          if (a <= 0.004) continue

          ctx.beginPath()
          ctx.arc(cx, cy, radius, -0.95, 0.95)
          ctx.lineWidth = 2.0 + (1 - t) * 1.4
          ctx.lineCap = "round"
          ctx.strokeStyle = Util.alpha(root.accent, a).toString()
          ctx.stroke()
        }
      }

      // --- The dish ------------------------------------------------------
      // A filled bluetooth rune. Glows with the accent while powered, drains to
      // a muted foreground when off.
      var runeColor = root.enabled ? root.accent : Util.alpha(root.foreground, 0.40)
      ctx.save()
      ctx.shadowColor = Util.alpha(root.accent, 0.55 * live * (0.4 + root.intensity * 0.6)).toString()
      ctx.shadowBlur = 10 * live * (0.35 + root.intensity * 0.65)

      var s = maxR * 0.62              // rune half-height
      var xs = s * 0.52                // rune half-width
      ctx.strokeStyle = runeColor.toString()
      ctx.lineWidth = Math.max(2.2, s * 0.20)
      ctx.lineJoin = "round"
      ctx.lineCap = "round"
      ctx.beginPath()
      // Classic bluetooth glyph: a vertical spine with two bowties.
      ctx.moveTo(cx - xs, cy - s * 0.42)
      ctx.lineTo(cx + xs, cy + s * 0.42)
      ctx.lineTo(cx, cy + s)
      ctx.lineTo(cx, cy - s)
      ctx.lineTo(cx + xs, cy - s * 0.42)
      ctx.lineTo(cx - xs, cy + s * 0.42)
      ctx.stroke()
      ctx.restore()

      // --- Dead slash ----------------------------------------------------
      // Only when powered down, drawn over the drained rune.
      if (dead > 0.02) {
        ctx.strokeStyle = Util.alpha(root.foreground, 0.72 * dead).toString()
        ctx.lineWidth = Math.max(2.4, s * 0.20)
        ctx.lineCap = "round"
        ctx.beginPath()
        ctx.moveTo(cx - s * 0.85, cy - s * 0.85)
        ctx.lineTo(cx + s * 0.85, cy + s * 0.85)
        ctx.stroke()
      }

      // --- Connected pips -------------------------------------------------
      // One orbiting dot per connected device, so a glance at the hero tells
      // you how much is attached without reading the list.
      if (live > 0.01 && root.deviceCount > 0) {
        var pips = Math.min(root.deviceCount, 6)
        for (var p = 0; p < pips; p++) {
          var ang = root.phase * 0.45 + (p / pips) * Math.PI * 2
          var orbit = maxR * 1.18
          var px = cx + Math.cos(ang) * orbit
          var py = cy + Math.sin(ang) * orbit * 0.58
          // Dim the pips on the far side of the orbit for a sense of depth.
          var depth = 0.45 + 0.55 * ((Math.sin(ang) + 1) / 2)
          ctx.beginPath()
          ctx.arc(px, py, 2.1 + depth * 1.0, 0, Math.PI * 2)
          ctx.fillStyle = Util.alpha(root.accent, 0.35 + depth * 0.5).toString()
          ctx.fill()
        }
      }
    }
  }
}
