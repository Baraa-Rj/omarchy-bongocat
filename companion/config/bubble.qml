// Speech bubble above BongoCat, shown by `bongocat-say "text"`.
// It is click-through, fades in and out, and closes itself.
// Text, colors, timing and position come from environment variables
// that bongocat-say sets.
import Quickshell
import Quickshell.Wayland
import QtQuick

ShellRoot {
    id: root

    readonly property string message: Quickshell.env("BUBBLE_TEXT") || "Meow!"
    readonly property color bg: Quickshell.env("BUBBLE_BG") || "#141b2d"
    readonly property color fg: Quickshell.env("BUBBLE_FG") || "#eef2ff"
    readonly property color border: Quickshell.env("BUBBLE_BORDER") || "#2de2e6"
    readonly property int showMs: parseInt(Quickshell.env("BUBBLE_MS") || "12000")
    // Distance from the screen's right and bottom edges to the tail's tip,
    // which should touch the top of the cat's head.
    readonly property int tipRight: parseInt(Quickshell.env("BUBBLE_TIP_RIGHT") || "40")
    readonly property int tipBottom: parseInt(Quickshell.env("BUBBLE_TIP_BOTTOM") || "38")

    readonly property int maxTextWidth: 280
    readonly property int pad: 12
    readonly property int radius: 10
    readonly property int tailH: 12
    readonly property int tailW: 14
    readonly property int edge: 8 // gap between the bubble and the screen edge

    PanelWindow {
        id: win
        anchors.bottom: true
        anchors.right: true
        margins.bottom: root.tipBottom
        margins.right: root.edge
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "bongocat-bubble"

        implicitWidth: box.width
        implicitHeight: box.height + root.tailH

        TextMetrics {
            id: measure
            font: label.font
            text: root.message
        }

        Item {
            id: bubble
            anchors.fill: parent
            opacity: 0
            scale: 0.85
            transformOrigin: Item.BottomRight

            Canvas {
                id: shape
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const w = box.width, h = box.height, r = root.radius;
                    const b = 1.5; // half the border width, so it isn't clipped
                    // The tail's tip, measured from this window's right edge.
                    const tipX = Math.max(r + root.tailW, Math.min(w - r - 2,
                                  w - (root.tipRight - root.edge)));
                    ctx.beginPath();
                    ctx.moveTo(r + b, b);
                    ctx.lineTo(w - r - b, b);
                    ctx.arcTo(w - b, b, w - b, r + b, r);
                    ctx.lineTo(w - b, h - r);
                    ctx.arcTo(w - b, h, w - r - b, h, r);
                    ctx.lineTo(tipX + 2, h);
                    ctx.lineTo(tipX, h + root.tailH - b);
                    ctx.lineTo(tipX - root.tailW, h);
                    ctx.lineTo(r + b, h);
                    ctx.arcTo(b, h, b, h - r, r);
                    ctx.lineTo(b, r + b);
                    ctx.arcTo(b, b, r + b, b, r);
                    ctx.closePath();
                    ctx.fillStyle = root.bg;
                    ctx.fill();
                    ctx.lineWidth = 2 * b;
                    ctx.strokeStyle = root.border;
                    ctx.stroke();
                }
            }

            Item {
                id: box
                width: label.width + 2 * root.pad
                height: label.height + 2 * root.pad

                Text {
                    id: label
                    x: root.pad
                    y: root.pad
                    width: Math.min(Math.ceil(measure.advanceWidth) + 2, root.maxTextWidth)
                    text: root.message
                    // Song titles and command lines end up here: never read them as markup.
                    textFormat: Text.PlainText
                    color: root.fg
                    wrapMode: Text.Wrap
                    font.pixelSize: 13
                    lineHeight: 1.15
                }
            }

            SequentialAnimation {
                running: true
                ParallelAnimation {
                    NumberAnimation { target: bubble; property: "opacity"; to: 1; duration: 220 }
                    NumberAnimation { target: bubble; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutBack }
                }
                PauseAnimation { duration: root.showMs }
                NumberAnimation { target: bubble; property: "opacity"; to: 0; duration: 400 }
                ScriptAction { script: Qt.quit() }
            }
        }
    }
}
