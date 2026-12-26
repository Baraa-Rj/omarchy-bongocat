// BongoCat companion: extra animations, interactions and gentle reminders.
// Started by `bongocat-companion`, which passes colors and the cat's position
// in environment variables. Control it with `bongocat-ctl`.
//
//   Left-click the cat   pet it: hearts float up and it plays its heart emote;
//                        pet it 5 times quickly and it purrs in a bubble
//   Right-click the cat  it says a motivational quote (bongocat-quote)
//   While it sleeps      z z Z drift up from its head
//   While you type fast  music notes fly out from its paws
//   While music plays    notes float gently; new songs are announced
//   Break reminder       after 50 active minutes without a 5-minute break
//   Water reminder       every 2 hours of active use
//   Late night           grumbles if you're at the computer between 00:00 and 06:00
//   Mood (Tamagotchi)    drops slowly while you work, pets raise it; a lonely
//                        cat asks for pets, a happy cat floats hearts. Saved in
//                        ~/.local/state/bongocat/mood.json
//   Focus (pomodoro)     bongocat-pomodoro turns this on: no music notes and no
//                        break reminders while you focus
//
// Only the cat itself takes clicks; everything else passes through.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import QtQuick

ShellRoot {
    id: root

    readonly property color heartColor: Quickshell.env("COMP_HEART") || "#ff3d9a"
    readonly property color zColor: Quickshell.env("COMP_Z") || "#c3cde8"
    readonly property color noteColor: Quickshell.env("COMP_NOTE") || "#2de2e6"
    readonly property color hotNoteColor: Quickshell.env("COMP_NOTE_HOT") || "#ffd166"
    readonly property int tipRight: parseInt(Quickshell.env("COMP_TIP_RIGHT") || "66")
    readonly property int tipBottom: parseInt(Quickshell.env("COMP_TIP_BOTTOM") || "56")
    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/bongocat"

    // Timings, in minutes.
    readonly property int breakAfter: 50
    readonly property int breakRepeat: 20
    readonly property int waterEvery: 120
    readonly property int lateNagEvery: 30
    readonly property int lonelyNagEvery: 45
    readonly property int moodDropEvery: 6 // minutes of activity per point lost

    readonly property int winW: 220
    readonly property int winH: 200
    // The top of the cat's head, in window coordinates.
    readonly property real headX: winW - tipRight
    readonly property real headY: winH - tipBottom

    property bool sleeping: false
    property bool frenzy: false
    property bool shown: true
    property bool focus: false
    property bool musicPlaying: false
    property int pets: 0
    property int mood: 70

    // Wall-clock bookkeeping, in milliseconds.
    property real activeSince: Date.now()
    property real lastBreakNag: 0
    property real lastLateNag: 0
    property real lastLonelyNag: 0
    property real lastAnyNag: 0
    property real lastSongAt: 0
    property string lastSong: ""
    property int activeMinutes: 0 // toward the next water reminder
    property int moodMinutes: 0 // toward the next mood point lost

    readonly property var purrs: [
        "Purrrr~ 💕",
        "More scratches please!",
        "You're the best human.",
        "Mrrp! Back to work, champ.",
        "*happy cat noises*"
    ]
    readonly property var breakLines: [
        "You've been at it for a while. Stand up and stretch! 🐾",
        "Break time! Look at something far away for 20 seconds 👀",
        "Time to stretch those paws. I'll keep your seat warm 🐱",
        "Quick break? Walk around, roll your shoulders, come back fresh ✨"
    ]
    readonly property var waterLines: [
        "Time for some water! 💧",
        "Hydration check! Drink a glass of water 💧",
        "Cats drink water. You should too 💧"
    ]
    readonly property var lateLines: [
        "It's past midnight... go to sleep, human 😾",
        "Even I'm asleep. Bed time? 🌙",
        "The code will still be here tomorrow. Sleep! 😴"
    ]
    readonly property var lonelyLines: [
        "I'm lonely... pet me? 🥺",
        "Hey... you forgot about me 😿",
        "A little pet would make my day 🐾"
    ]

    // ---- The cat's state ---------------------------------------------------

    Process {
        id: watcher
        command: ["bongocat", "--subscribe"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    const s = JSON.parse(data);
                    root.sleeping = s.sleeping === true;
                    root.frenzy = s.frenzy === true;
                    const mon = (s.monitors || [])[0];
                    root.shown = !s.hidden && (!mon || mon.visible !== false);
                } catch (e) {}
            }
        }
        onExited: {
            root.sleeping = false;
            root.frenzy = false;
            restart.start();
        }
    }
    Timer {
        id: restart
        interval: 3000
        onTriggered: watcher.running = true
    }

    // ---- Activity: is anyone at the computer? -----------------------------

    // Five minutes without input counts as a break.
    IdleMonitor {
        id: onBreak
        timeout: 300
        respectInhibitors: false
        onIsIdleChanged: {
            if (!isIdle) {
                root.activeSince = Date.now();
                root.lastBreakNag = 0;
            }
        }
    }
    // One minute without input: not actively using it right now.
    IdleMonitor {
        id: away
        timeout: 60
        respectInhibitors: false
    }

    // Once a minute: reminders and mood.
    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: root.everyMinute()
    }

    function everyMinute() {
        const now = Date.now();
        const min = 60000;
        if (away.isIdle) return;

        // Mood drops slowly while you work.
        moodMinutes += 1;
        if (moodMinutes >= moodDropEvery) {
            moodMinutes = 0;
            setMood(mood - 1);
        }

        // Late at night: grumble.
        const hour = new Date().getHours();
        if (hour < 6 && now - lastLateNag >= lateNagEvery * min) {
            if (nag(lateLines)) lastLateNag = now;
            return;
        }

        // Break reminder (the pomodoro has its own breaks).
        if (!focus && now - activeSince >= breakAfter * min
                && now - lastBreakNag >= breakRepeat * min) {
            if (nag(breakLines)) lastBreakNag = now;
            return;
        }

        activeMinutes += 1;
        if (activeMinutes >= waterEvery) {
            if (nag(waterLines)) activeMinutes = 0;
            return;
        }

        if (mood < 25 && now - lastLonelyNag >= lonelyNagEvery * min) {
            if (nag(lonelyLines)) lastLonelyNag = now;
        }
    }

    // Say one of the lines, but never two reminders within two minutes.
    function nag(lines) {
        const now = Date.now();
        if (now - lastAnyNag < 120000) return false;
        lastAnyNag = now;
        say(lines[Math.floor(Math.random() * lines.length)]);
        return true;
    }

    function say(text) {
        Quickshell.execDetached(["bongocat-say", text]);
    }

    // ---- Mood (Tamagotchi) ------------------------------------------------

    FileView {
        id: moodFile
        path: root.stateDir + "/mood.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const m = JSON.parse(text()).mood;
                if (typeof m === "number") root.mood = Math.max(0, Math.min(100, m));
            } catch (e) {}
        }
    }
    Timer {
        id: saveMood
        interval: 3000
        onTriggered: moodFile.setText(JSON.stringify({ mood: root.mood }) + "\n")
    }
    function setMood(value) {
        mood = Math.max(0, Math.min(100, Math.round(value)));
        saveMood.restart();
    }

    // A happy cat floats a heart now and then.
    Timer {
        interval: 200000
        repeat: true
        running: root.mood >= 80 && root.shown && !root.sleeping
        onTriggered: if (Math.random() < 0.6) heartDelay.createObject(root, { index: 0 })
    }

    // ---- Music --------------------------------------------------------------

    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property MprisPlayer modelData
            target: modelData
            function onPostTrackChanged() { root.announce(modelData); }
            function onIsPlayingChanged() {
                root.checkMusic();
                if (modelData.isPlaying) root.announce(modelData);
            }
        }
    }
    Timer {
        interval: 3000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.checkMusic()
    }
    function checkMusic() {
        musicPlaying = Mpris.players.values.some(p => p.isPlaying);
    }
    function announce(player) {
        if (!player || !player.isPlaying) return;
        const title = (player.trackTitle || "").trim();
        if (!title) return;
        const artist = (player.trackArtist || "").trim();
        const song = artist ? title + " — " + artist : title;
        const now = Date.now();
        if (song === lastSong || now - lastSongAt < 20000) return;
        lastSong = song;
        lastSongAt = now;
        say("🎵 Now playing: " + song);
    }

    // Gentle notes while music plays.
    Timer {
        interval: 900
        repeat: true
        running: root.musicPlaying && !root.frenzy && !root.sleeping && !root.focus && root.shown
        onTriggered: root.spawnNote(true)
    }

    // ---- The window ---------------------------------------------------------

    PanelWindow {
        id: win
        visible: root.shown
        anchors.bottom: true
        anchors.right: true
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        implicitWidth: root.winW
        implicitHeight: root.winH
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "bongocat-companion"
        mask: Region { item: hitbox }

        Item {
            id: stage
            anchors.fill: parent
        }

        // The cat's body: from just left of its left paw to past its right
        // paw, and from its ears down to the bottom of the screen.
        MouseArea {
            id: hitbox
            x: root.headX - 46
            y: root.headY - 12
            width: 104
            height: root.winH - y
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    Quickshell.execDetached(["bongocat-quote"]);
                    return;
                }
                root.pet();
            }
        }

        Component {
            id: particle
            Text {
                id: p
                property real dx: 0
                property real rise: 60
                property int life: 1600
                property real startScale: 0.6
                property real endScale: 1.2
                font.pixelSize: 16
                font.bold: true
                opacity: 0
                scale: startScale
                SequentialAnimation {
                    running: true
                    ParallelAnimation {
                        NumberAnimation { target: p; property: "y"; to: p.y - p.rise; duration: p.life; easing.type: Easing.OutQuad }
                        NumberAnimation { target: p; property: "x"; to: p.x + p.dx; duration: p.life; easing.type: Easing.InOutSine }
                        NumberAnimation { target: p; property: "scale"; to: p.endScale; duration: p.life }
                        SequentialAnimation {
                            NumberAnimation { target: p; property: "opacity"; to: 1; duration: p.life * 0.15 }
                            PauseAnimation { duration: p.life * 0.45 }
                            NumberAnimation { target: p; property: "opacity"; to: 0; duration: p.life * 0.4 }
                        }
                    }
                    ScriptAction { script: p.destroy() }
                }
            }
        }
    }

    // ---- Commands -----------------------------------------------------------
    // bongocat-ctl pet | zzz | notes | mood | focus true|false
    IpcHandler {
        target: "bongocat"
        function pet(): void { root.pet(); }
        function zzz(): void { for (let i = 0; i < 3; i++) zDelay.createObject(root, { index: i }); }
        function notes(): void { for (let i = 0; i < 8; i++) noteDelay.createObject(root, { index: i }); }
        function mood(): int { return root.mood; }
        function focus(on: bool): void { root.focus = on; }
        function remind(kind: string): void {
            const lines = { break: root.breakLines, water: root.waterLines, late: root.lateLines, lonely: root.lonelyLines }[kind];
            if (lines) root.say(lines[Math.floor(Math.random() * lines.length)]);
        }
    }
    Component {
        id: zDelay
        Timer {
            property int index: 0
            interval: 1 + index * 900
            running: true
            onTriggered: { root.spawnZ(); destroy(); }
        }
    }
    Component {
        id: noteDelay
        Timer {
            property int index: 0
            interval: 1 + index * 220
            running: true
            onTriggered: { root.spawnNote(false); destroy(); }
        }
    }

    // ---- Animations ---------------------------------------------------------

    function spawn(props) {
        particle.createObject(stage, props);
    }

    function rand(lo, hi) {
        return lo + Math.random() * (hi - lo);
    }

    function pet() {
        Quickshell.execDetached(["bongocat", "--emote", "heart"]);
        for (let i = 0; i < 3; i++) {
            heartDelay.createObject(root, { index: i });
        }
        setMood(mood + 4);
        pets += 1;
        petReset.restart();
        if (pets >= 5) {
            pets = 0;
            say(purrs[Math.floor(Math.random() * purrs.length)]);
        }
    }

    // Staggers the hearts of one pet.
    Component {
        id: heartDelay
        Timer {
            property int index: 0
            interval: 1 + index * 140
            running: true
            onTriggered: {
                root.spawn({
                    text: "♥",
                    color: root.heartColor,
                    x: root.headX + root.rand(-22, 14),
                    y: root.headY - 4,
                    dx: root.rand(-18, 18),
                    rise: root.rand(55, 80),
                    life: 1500,
                    "font.pixelSize": Math.round(root.rand(13, 20))
                });
                destroy();
            }
        }
    }

    Timer {
        id: petReset
        interval: 4000
        onTriggered: root.pets = 0
    }

    // z z Z while asleep.
    property int zStep: 0
    Timer {
        interval: 1300
        repeat: true
        running: root.sleeping && root.shown
        triggeredOnStart: true
        onTriggered: root.spawnZ()
    }

    function spawnZ() {
        const big = zStep % 3 === 2;
        zStep += 1;
        spawn({
            text: big ? "Z" : "z",
            color: zColor,
            x: headX + 14,
            y: headY + 2,
            dx: rand(22, 34),
            rise: rand(45, 60),
            life: 2600,
            startScale: 0.5,
            endScale: big ? 1.5 : 1.1,
            "font.pixelSize": 14
        });
    }

    // Music notes while drumming in a frenzy, alternating paws.
    property int noteStep: 0
    Timer {
        interval: 220
        repeat: true
        running: root.frenzy && !root.sleeping && root.shown
        triggeredOnStart: true
        onTriggered: root.spawnNote(false)
    }

    // gentle: slower, smaller notes rising above the head, for music playing.
    function spawnNote(gentle) {
        const left = noteStep % 2 === 0;
        noteStep += 1;
        spawn({
            text: Math.random() < 0.5 ? "♪" : "♫",
            color: Math.random() < 0.5 ? noteColor : hotNoteColor,
            x: gentle ? headX + rand(-20, 10) : headX + (left ? -40 : 34),
            y: gentle ? headY - 2 : headY + 22,
            dx: gentle ? rand(-14, 14) : (left ? rand(-36, -18) : rand(6, 16)), // less room on the right: the screen edge
            rise: gentle ? rand(50, 70) : rand(40, 65),
            life: gentle ? 2200 : 1100,
            "font.pixelSize": Math.round(gentle ? rand(11, 14) : rand(13, 18))
        });
    }
}
