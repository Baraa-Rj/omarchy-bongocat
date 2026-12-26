// BongoCat in the bar: a cat icon that shows whether the cat is awake,
// asleep or hidden, with the pomodoro countdown next to it while one runs.
//   Left click    a card with the state, mood and pomodoro
//   Right click   pet the cat
//   Middle click  show or hide the cat
// Event-driven: follows `bongocat --subscribe` and watches the mood and
// pomodoro files; the only timer ticks while a pomodoro is running.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

BarWidget {
  id: root
  moduleName: "baraa.bongocat"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property string home: Quickshell.env("HOME")
  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

  property bool running: false
  property bool hidden: false
  property bool asleep: false
  property int mood: -1
  property string pomoPhase: "off" // off, focus or break
  property real pomoEnd: 0 // epoch seconds
  property real now: Date.now() / 1000

  property bool popupOpen: false
  function close() { popupOpen = false }

  readonly property string catState: !running ? "off" : hidden ? "hidden" : asleep ? "napping" : "awake"
  readonly property int pomoLeft: Math.max(0, Math.round(pomoEnd - now))
  readonly property string pomoText: Math.floor(pomoLeft / 60) + ":" + String(pomoLeft % 60).padStart(2, "0")
  readonly property string icon: catState === "hidden" || catState === "off" ? "󰈉" : catState === "napping" ? "󰒲" : "󰄛"

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // ---- Data -----------------------------------------------------------------

  Process {
    id: status
    command: ["bongocat", "--subscribe"]
    running: true
    stdout: SplitParser {
      onRead: data => {
        try {
          const s = JSON.parse(data);
          root.running = true;
          root.hidden = s.hidden === true;
          root.asleep = s.sleeping === true;
        } catch (e) {}
      }
    }
    onExited: {
      root.running = false;
      retry.start();
    }
  }
  Timer {
    id: retry
    interval: 5000
    onTriggered: status.running = true
  }

  FileView {
    path: root.home + "/.local/state/bongocat/mood.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        const m = JSON.parse(text()).mood;
        if (typeof m === "number") root.mood = Math.max(0, Math.min(100, Math.round(m)));
      } catch (e) {}
    }
  }

  // "<phase> <end-epoch>", written by bongocat-pomodoro and deleted when it ends.
  FileView {
    path: root.runtimeDir + "/bongocat-pomodoro/state"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      const parts = text().trim().split(/\s+/);
      const end = parseInt(parts[1]);
      if ((parts[0] === "focus" || parts[0] === "break") && end > 0) {
        root.pomoPhase = parts[0];
        root.pomoEnd = end;
        root.now = Date.now() / 1000;
      } else {
        root.pomoPhase = "off";
      }
    }
    onLoadFailed: root.pomoPhase = "off"
  }
  Timer {
    interval: 1000
    repeat: true
    running: root.pomoPhase !== "off"
    onTriggered: {
      root.now = Date.now() / 1000;
      if (root.pomoLeft <= 0 && root.pomoEnd < root.now - 5) root.pomoPhase = "off";
    }
  }

  // ---- Bar --------------------------------------------------------------------

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.pomoPhase === "off" ? root.icon : root.icon + " 🍅 " + root.pomoText
    tooltipText: strings.t("tooltip")
    active: root.mood >= 0 && root.mood < 25
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.bar.run(root.home + "/.local/bin/bongocat-ctl pet");
      } else if (mouseButton === Qt.MiddleButton) {
        root.bar.run(root.home + "/.local/bin/bongocat-ctl toggle");
      } else {
        root.popupOpen = !root.popupOpen;
      }
    }
  }

  // ---- Card -------------------------------------------------------------------

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(280))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)

      Text {
        textFormat: Text.PlainText
        text: root.icon + "  " + strings.t("title")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Text {
        textFormat: Text.PlainText
        text: strings.t("row.state").arg(strings.t("state." + root.catState))
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
      Text {
        visible: root.mood >= 0
        textFormat: Text.PlainText
        text: strings.t("row.mood").arg(Commons.I18n.formatNumber(root.mood))
          .arg(strings.t(root.mood >= 70 ? "mood.happy" : root.mood >= 25 ? "mood.content" : "mood.lonely"))
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
      Text {
        textFormat: Text.PlainText
        text: root.pomoPhase === "off" ? strings.t("row.pomodoro.off")
          : strings.t("row.pomodoro." + root.pomoPhase).arg(root.pomoText)
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
      Text {
        textFormat: Text.PlainText
        text: strings.t("hint")
        color: Commons.Color.popups.text
        opacity: 0.6
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
    }
  }
}
