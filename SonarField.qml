import QtQuick
import qs.Commons
import qs.Commons as Commons

// The panel's hero. A sonar dish that pings outward while the adapter scans,
// idle-breathes while it is merely on, and collapses to a drained, slashed rune
// when Bluetooth is off.
//
// CPU NOTE — why almost nothing here is drawn per frame:
// The first cut animated everything inside one Canvas driven by a FrameAnimation
// phase. Re-rasterising that canvas every frame cost ~35% of a core while the
// panel was open, which starved the rest of the shell. Now the only Canvas is
// the rune, painted once per state/theme change, and every moving part is a
// scene-graph item animated by the compositor: scale and opacity interpolation
// costs no rasterisation at all.
Item {
  id: root

  property bool scanning: false   // adapter.discovering
  property bool enabled: true     // adapter powered
  property int deviceCount: 0     // connected devices, drawn as orbiting pips
  property color accent: Commons.Color.accent
  property color foreground: Commons.Color.popups.text

  // Rings ping fast and bright while scanning, slow and faint when idle.
  readonly property int pingPeriod: scanning ? 1500 : 3200
  readonly property real pingPeak: scanning ? 0.55 : 0.20

  readonly property real dishX: height / 2 + 2
  readonly property real dishY: height / 2
  readonly property real maxR: height * 0.52

  // ---- Sonar pings ----------------------------------------------------
  // Three expanding rings, staggered by a third of the period. Pure scale +
  // opacity animation, so these cost nothing to move.
  Repeater {
    model: 3

    Rectangle {
      id: ping
      required property int index

      visible: root.enabled
      width: root.maxR * 2
      height: width
      radius: width / 2
      x: root.dishX - width / 2
      y: root.dishY - height / 2

      color: "transparent"
      border.width: 2
      border.color: root.accent
      opacity: 0
      // Start collapsed at the dish; the animation grows it outward.
      scale: 0.3

      SequentialAnimation {
        running: ping.visible
        loops: Animation.Infinite

        // Stagger each ring so they emit in sequence rather than together.
        PauseAnimation { duration: ping.index * root.pingPeriod / 3 }

        ParallelAnimation {
          NumberAnimation {
            target: ping; property: "scale"
            from: 0.3; to: 1.35
            duration: root.pingPeriod
            easing.type: Easing.OutQuad
          }
          SequentialAnimation {
            NumberAnimation {
              target: ping; property: "opacity"
              from: 0; to: root.pingPeak
              duration: root.pingPeriod * 0.25
            }
            NumberAnimation {
              target: ping; property: "opacity"
              to: 0
              duration: root.pingPeriod * 0.75
              easing.type: Easing.InQuad
            }
          }
        }
      }
    }
  }

  // ---- Orbiting connection pips ---------------------------------------
  // One dot per connected device on a slowly rotating carrier. Rotating the
  // container is a single scene-graph transform, regardless of pip count.
  Item {
    id: orbit
    visible: root.enabled && root.deviceCount > 0
    width: root.maxR * 2.36
    height: root.maxR * 1.36
    x: root.dishX - width / 2
    y: root.dishY - height / 2

    RotationAnimation on rotation {
      running: orbit.visible
      loops: Animation.Infinite
      from: 0; to: 360
      duration: 14000
    }

    Repeater {
      model: Math.min(root.deviceCount, 6)

      Rectangle {
        required property int index
        readonly property real ang: (index / Math.min(root.deviceCount, 6)) * Math.PI * 2
        width: 5; height: 5; radius: 2.5
        color: root.accent
        opacity: 0.75
        x: orbit.width / 2 + Math.cos(ang) * (orbit.width / 2 - 3) - width / 2
        y: orbit.height / 2 + Math.sin(ang) * (orbit.height / 2 - 3) - height / 2
      }
    }
  }

  // ---- The dish -------------------------------------------------------
  // Static Canvas: repaints only when the palette or power state changes.
  Canvas {
    id: rune
    anchors.fill: parent
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Cooperative

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      var h = height
      if (width <= 0 || h <= 0) return

      var cx = root.dishX
      var cy = root.dishY
      var s = root.maxR * 0.62          // rune half-height
      var xs = s * 0.52                 // rune half-width

      ctx.save()
      ctx.shadowColor = Util.alpha(root.accent, root.enabled ? 0.55 : 0).toString()
      ctx.shadowBlur = root.enabled ? 9 : 0
      ctx.strokeStyle = (root.enabled ? root.accent : Util.alpha(root.foreground, 0.40)).toString()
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

      if (!root.enabled) {
        ctx.strokeStyle = Util.alpha(root.foreground, 0.72).toString()
        ctx.lineWidth = Math.max(2.4, s * 0.20)
        ctx.lineCap = "round"
        ctx.beginPath()
        ctx.moveTo(cx - s * 0.85, cy - s * 0.85)
        ctx.lineTo(cx + s * 0.85, cy + s * 0.85)
        ctx.stroke()
      }
    }
  }

  // Data-driven repaints only.
  onEnabledChanged: rune.requestPaint()
  onAccentChanged: rune.requestPaint()
  onForegroundChanged: rune.requestPaint()
}
