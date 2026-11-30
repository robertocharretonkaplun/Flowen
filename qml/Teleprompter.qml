import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Teleprompter: the open page in large type, scrolling up at a steady reading pace, as studio prompters.
// The pace is in words per minute over this script, so the times shown are the times it takes to read it.
// A guide line with arrows marks where to read (the upper third, where the eyes stay near the camera) and
// what was read dims; a 3-2-1 countdown starts it; mirroring serves beam-splitter glass.
// Keys, as with a presentation clicker: Espacio starts or pauses, ↑/↓ change the speed, ←/→ move a line,
// RePág/AvPág a paragraph, Inicio goes back to the start, + and − change the size, M mirrors, F11 fills
// the screen and Esc leaves. The mouse wheel moves the text by hand; a click starts or pauses.
Rectangle {
    id: prompter
    property var script: []              // prompter.js: [{index, kind, level, indent, html, words}]
    property int startIndex: -1          // the block to start at (where you were writing), -1 the top
    property bool fullScreen: false
    signal closeRequested(int index)     // with the block at the guide, to show it in the page
    signal fullScreenRequested(bool on)

    // Settings, kept between sessions.
    function stored(key, fallback) {
        const value = backend.preference("prompter/" + key, fallback)
        return value === undefined || value === null || value === "" ? fallback : value
    }
    function save(key, value) { backend.setPreference("prompter/" + key, value) }
    property int wpm: Math.max(40, Math.min(400, Number(stored("wpm", 140)) || 140))
    property int size: Math.max(24, Math.min(120, Number(stored("size", 52)) || 52))
    property int widthPercent: Number(stored("width", 70)) || 70
    property real guide: Number(stored("guide", 0.33)) || 0.33
    property bool mirrorX: String(stored("mirrorX", "false")) === "true"
    property bool mirrorY: String(stored("mirrorY", "false")) === "true"
    property bool countdown: String(stored("countdown", "true")) !== "false"
    property bool dimRead: String(stored("dim", "true")) !== "false"
    property string look: String(stored("look", "dark"))
    onWpmChanged: save("wpm", wpm)
    onSizeChanged: save("size", size)
    onWidthPercentChanged: save("width", widthPercent)
    onGuideChanged: save("guide", guide)
    onMirrorXChanged: save("mirrorX", mirrorX ? "true" : "false")
    onMirrorYChanged: save("mirrorY", mirrorY ? "true" : "false")
    onCountdownChanged: save("countdown", countdown ? "true" : "false")
    onDimReadChanged: save("dim", dimRead ? "true" : "false")
    onLookChanged: save("look", look)

    // White on black (the studio classic), black on white, or the colours of Flowen's theme.
    readonly property color paper: look === "light" ? "#FAFAF7" : look === "theme" ? Theme.canvas : "#000000"
    readonly property color ink: look === "light" ? "#151515" : look === "theme" ? Theme.text : "#F4F2EC"
    readonly property color cue: Theme.accent
    color: paper

    // Where the text is. contentY 0 puts the first line on the guide; endY puts the last one there.
    property bool playing: false
    property int counting: 0
    readonly property int totalWords: { let n = 0; for (const e of script) n += e.words; return n }
    readonly property real guideY: Math.round(height*guide)
    readonly property real textTop: guideY-Math.round(size*0.75)
    readonly property real endY: Math.max(0, column.height-size)
    readonly property real speed: totalWords > 0 ? wpm/60*column.height/totalWords : 0     // pixels per second
    readonly property real progress: endY > 0 ? Math.min(1, Math.max(0, view.contentY/endY)) : 0
    readonly property int totalSeconds: totalWords > 0 ? Math.round(totalWords/wpm*60) : 0
    readonly property int leftSeconds: Math.round(totalSeconds*(1-progress))
    readonly property bool finished: endY > 0 && view.contentY >= endY-1
    function clock(seconds) { return Math.floor(seconds/60) + ":" + String(seconds % 60).padStart(2, "0") }

    function begin() {
        playing = false; counting = 0; tick.stop()
        view.contentY = 0
        prompter.forceActiveFocus()
        controls.show()
        starter.restart()
    }
    // Once the script is laid out: start at the block you were writing in.
    Timer {
        id: starter; interval: 60
        onTriggered: {
            if (prompter.startIndex < 0) return
            for (let k = 0; k < repeater.count; ++k)
                if (prompter.script[k].index >= prompter.startIndex) { view.contentY = Math.min(repeater.itemAt(k).y, prompter.endY); break }
        }
    }
    function toggle() {
        if (counting) { counting = 0; tick.stop(); return }
        if (playing) { playing = false; return }
        if (!totalWords) return
        if (finished) view.contentY = 0
        if (countdown) { counting = 3; tick.restart() } else playing = true
    }
    function restart() { playing = false; counting = 0; tick.stop(); move(0) }
    function faster(step) { wpm = Math.max(40, Math.min(400, wpm+step)) }
    // Bigger or smaller text, staying at the same point of the script.
    function bigger(step) {
        const at = progress
        size = Math.max(24, Math.min(120, size+step))
        Qt.callLater(function() { view.contentY = at*prompter.endY })
    }
    function move(y) {
        glide.stop()
        glide.to = Math.max(0, Math.min(endY, y))
        glide.start()
    }
    // Where the text is going: a jump still gliding counts as done, so quick presses add up.
    function aim() { return glide.running ? glide.to : view.contentY }
    function nudge(lines) { move(aim()+lines*size*1.25) }
    // The previous or next paragraph's first line onto the guide.
    function jump(direction) {
        const y = aim()
        let target = direction > 0 ? endY : 0
        for (let k = 0; k < repeater.count; ++k) {
            const top = repeater.itemAt(k).y
            if (direction > 0 && top > y+2) { target = top; break }
            if (direction < 0 && top < y-2) target = top
        }
        move(target)
    }
    function blockAtGuide() {
        let index = -1
        for (let k = 0; k < repeater.count; ++k) if (repeater.itemAt(k).y <= view.contentY+2) index = script[k].index
        return index
    }
    function close() { playing = false; counting = 0; tick.stop(); closeRequested(blockAtGuide()) }

    focus: visible
    Keys.onPressed: function(event) {
        const k = event.key
        if (k === Qt.Key_Space) toggle()
        else if (k === Qt.Key_Up) faster(10)
        else if (k === Qt.Key_Down) faster(-10)
        else if (k === Qt.Key_Left) nudge(-1)
        else if (k === Qt.Key_Right) nudge(1)
        else if (k === Qt.Key_PageDown) jump(1)
        else if (k === Qt.Key_PageUp) jump(-1)
        else if (k === Qt.Key_Home) restart()
        else if (k === Qt.Key_Plus || k === Qt.Key_Equal) bigger(4)
        else if (k === Qt.Key_Minus) bigger(-4)
        else if (k === Qt.Key_M) mirrorX = !mirrorX
        else if (k === Qt.Key_F11) fullScreenRequested(!fullScreen)
        else if (k === Qt.Key_Escape) close()
        else return
        event.accepted = true
        controls.show()
    }

    // The steady scroll, one step per frame; it holds while the text is dragged by hand.
    FrameAnimation {
        running: prompter.visible && prompter.playing
        onTriggered: {
            if (view.dragging || view.flicking || glide.running) return
            const next = view.contentY+prompter.speed*frameTime
            if (next >= prompter.endY) { view.contentY = prompter.endY; prompter.playing = false }
            else view.contentY = next
        }
    }
    NumberAnimation { id: glide; target: view; property: "contentY"; duration: 260; easing.type: Easing.OutCubic }
    Timer {
        id: tick; interval: 1000; repeat: true
        onTriggered: { prompter.counting -= 1; if (prompter.counting <= 0) { stop(); prompter.playing = true } }
    }
    onPlayingChanged: controls.show()
    HoverHandler { onPointChanged: controls.show() }

    // What is read, mirrored as a whole when asked (the controls stay readable).
    Item {
        id: stage
        anchors.fill: parent
        transform: Scale {
            origin.x: stage.width/2; origin.y: stage.height/2
            xScale: prompter.mirrorX ? -1 : 1; yScale: prompter.mirrorY ? -1 : 1
        }
        Flickable {
            id: view; objectName: "prompterView"
            anchors.fill: parent
            contentWidth: width
            contentHeight: prompter.textTop+column.height+prompter.height-prompter.guideY
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            // A click on the text starts or pauses; the wheel and dragging move it by hand.
            TapHandler { onTapped: { prompter.toggle(); prompter.forceActiveFocus() } }
            Column {
                id: column
                y: prompter.textTop
                width: Math.round(view.width*prompter.widthPercent/100)
                x: Math.round((view.width-width)/2)
                spacing: Math.round(prompter.size*0.55)
                Repeater {
                    id: repeater
                    model: prompter.script
                    delegate: Text {
                        required property var modelData
                        required property int index
                        objectName: "prompterLine-" + index
                        width: column.width
                        height: modelData.kind === "divider" ? Math.round(prompter.size*0.6) : implicitHeight
                        leftPadding: modelData.indent*Math.round(prompter.size*0.9)
                        text: modelData.html
                        textFormat: Text.RichText
                        wrapMode: Text.WordWrap
                        color: prompter.ink
                        opacity: modelData.kind === "image" ? 0.75 : 1
                        lineHeight: 1.22
                        font.family: Theme.family
                        font.pixelSize: Math.round(prompter.size*(modelData.kind === "title" ? 1.2 : modelData.kind === "heading" ? (modelData.level === 1 ? 1.15 : 1.08)
                                                                   : modelData.kind === "code" ? 0.85 : 1))
                        font.weight: modelData.kind === "title" || modelData.kind === "heading" ? Font.DemiBold : Font.Normal
                        font.italic: modelData.kind === "quote"
                        Rectangle {
                            visible: parent.modelData.kind === "divider"
                            anchors.centerIn: parent; width: parent.width*0.3; height: 2; radius: 1
                            color: prompter.ink; opacity: 0.35
                        }
                    }
                }
            }
        }
        // What was read fades above the guide; the guide band and its arrows mark the reading line.
        Rectangle {
            visible: prompter.dimRead
            width: parent.width; height: Math.max(0, prompter.guideY-Math.round(prompter.size*0.8))
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(prompter.paper.r, prompter.paper.g, prompter.paper.b, 0.9) }
                GradientStop { position: 1; color: Qt.rgba(prompter.paper.r, prompter.paper.g, prompter.paper.b, 0.4) }
            }
        }
        Rectangle {
            objectName: "prompterGuide"
            y: prompter.guideY-Math.round(prompter.size*0.78); width: parent.width; height: Math.round(prompter.size*1.56)
            color: Qt.rgba(prompter.cue.r, prompter.cue.g, prompter.cue.b, 0.10)
            Text { anchors.verticalCenter: parent.verticalCenter; x: 18; text: "▶"; color: prompter.cue; font.pixelSize: Math.round(prompter.size*0.55) }
            Text { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: 18; text: "◀"; color: prompter.cue; font.pixelSize: Math.round(prompter.size*0.55) }
        }
    }
    Label {
        visible: !prompter.totalWords
        anchors.centerIn: parent
        text: "Esta página no tiene texto para leer."
        color: prompter.ink; opacity: 0.7; font.pixelSize: 22
    }
    // 3, 2, 1.
    Rectangle {
        objectName: "prompterCountdown"
        visible: prompter.counting > 0
        anchors.centerIn: parent
        width: 160; height: 160; radius: 80
        color: Qt.rgba(0, 0, 0, 0.55); border.color: prompter.cue; border.width: 3
        Text { anchors.centerIn: parent; text: prompter.counting; color: "#FFFFFF"; font.pixelSize: 84; font.weight: Font.DemiBold }
    }

    // The controls, at the bottom; while it runs they fade after a moment and come back with the mouse.
    Rectangle {
        id: controls; objectName: "prompterControls"
        property bool shown: true
        function show() { shown = true; hideTimer.restart() }
        Timer { id: hideTimer; interval: 2600; onTriggered: if (prompter.playing) controls.shown = false }
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 22
        width: Math.min(bar.implicitWidth+28, parent.width-24)
        height: bar.implicitHeight+26
        radius: Theme.radiusPanel; color: Theme.surface; border.color: Theme.line
        opacity: shown || !prompter.playing ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        // Clicks on the panel stay in it.
        MouseArea { anchors.fill: parent; onClicked: prompter.forceActiveFocus() }
        Rectangle {
            x: 14; y: 8; width: parent.width-28; height: 3; radius: 1.5; color: Theme.hover
            Rectangle { width: parent.width*prompter.progress; height: parent.height; radius: 1.5; color: prompter.cue }
        }
        // The keyboard stays with the teleprompter: these buttons never take the focus.
        component Key: UiButton { focusPolicy: Qt.NoFocus; implicitHeight: 34 }
        RowLayout {
            id: bar
            x: 14; y: 16; spacing: 6
            Key { objectName: "prompterClose"; symbol: "close"; quiet: true; implicitWidth: 34; hint: "Salir (Esc)"; onClicked: prompter.close() }
            Key { objectName: "prompterRestart"; symbol: "up"; quiet: true; implicitWidth: 34; hint: "Volver al inicio (Inicio)"; onClicked: prompter.restart() }
            Key {
                objectName: "prompterPlay"; primary: true; implicitWidth: 112
                text: prompter.counting ? "Cancelar" : prompter.playing ? "❚❚  Pausa" : prompter.finished ? "↺  Repetir" : "▶  Iniciar"
                hint: "Iniciar o pausar (Espacio)"
                onClicked: prompter.toggle()
            }
            Rectangle { implicitWidth: 1; implicitHeight: 24; color: Theme.line; Layout.leftMargin: 4; Layout.rightMargin: 4 }
            Key { objectName: "prompterSlower"; text: "−"; quiet: true; implicitWidth: 34; hint: "Más lento (↓)"; onClicked: prompter.faster(-10) }
            Label {
                objectName: "prompterSpeed"
                text: prompter.wpm + " ppm"; color: Theme.text; font.pixelSize: 13; font.weight: Font.DemiBold; font.features: {"tnum": 1}
                horizontalAlignment: Text.AlignHCenter; Layout.minimumWidth: 64
                ToolTip.visible: speedHover.hovered; ToolTip.delay: 400; ToolTip.text: "Palabras por minuto. Lo habitual al hablar: 130 a 160."
                HoverHandler { id: speedHover }
            }
            Key { objectName: "prompterFaster"; text: "+"; quiet: true; implicitWidth: 34; hint: "Más rápido (↑)"; onClicked: prompter.faster(10) }
            Rectangle { implicitWidth: 1; implicitHeight: 24; color: Theme.line; Layout.leftMargin: 4; Layout.rightMargin: 4 }
            Key { objectName: "prompterSmaller"; text: "A−"; quiet: true; implicitWidth: 38; hint: "Texto más pequeño (−)"; onClicked: prompter.bigger(-4) }
            Key { objectName: "prompterBigger"; text: "A+"; quiet: true; implicitWidth: 38; hint: "Texto más grande (+)"; onClicked: prompter.bigger(4) }
            Key {
                id: settingsKey; objectName: "prompterSettings"; symbol: "settings"; quiet: true; implicitWidth: 34; hint: "Ajustes del teleprompter"
                onClicked: options.popup(settingsKey, 0, -options.implicitHeight-8)
                UiMenu {
                    id: options; minWidth: 250
                    onClosed: prompter.forceActiveFocus()
                    UiMenu {
                        title: "Ancho del texto"; glyph: "expand"
                        UiMenuItem { text: "Estrecho"; marked: prompter.widthPercent === 55; onTriggered: prompter.widthPercent = 55 }
                        UiMenuItem { text: "Medio"; marked: prompter.widthPercent === 70; onTriggered: prompter.widthPercent = 70 }
                        UiMenuItem { text: "Ancho"; marked: prompter.widthPercent === 88; onTriggered: prompter.widthPercent = 88 }
                    }
                    UiMenu {
                        title: "Línea guía"; glyph: "target"
                        UiMenuItem { text: "Arriba"; marked: prompter.guide === 0.25; onTriggered: prompter.guide = 0.25 }
                        UiMenuItem { text: "Tercio superior"; marked: prompter.guide === 0.33; onTriggered: prompter.guide = 0.33 }
                        UiMenuItem { text: "Centro"; marked: prompter.guide === 0.5; onTriggered: prompter.guide = 0.5 }
                    }
                    UiMenu {
                        title: "Colores"; glyph: "palette"
                        UiMenuItem { text: "Blanco sobre negro"; marked: prompter.look === "dark"; onTriggered: prompter.look = "dark" }
                        UiMenuItem { text: "Negro sobre blanco"; marked: prompter.look === "light"; onTriggered: prompter.look = "light" }
                        UiMenuItem { text: "Tema de Flowen"; marked: prompter.look === "theme"; onTriggered: prompter.look = "theme" }
                    }
                    UiMenuSeparator {}
                    UiMenuItem { objectName: "prompterMirror"; text: "Espejo horizontal    M"; marked: prompter.mirrorX; onTriggered: prompter.mirrorX = !prompter.mirrorX }
                    UiMenuItem { text: "Espejo vertical"; marked: prompter.mirrorY; onTriggered: prompter.mirrorY = !prompter.mirrorY }
                    UiMenuItem { text: "Cuenta regresiva 3-2-1"; marked: prompter.countdown; onTriggered: prompter.countdown = !prompter.countdown }
                    UiMenuItem { text: "Atenuar lo leído"; marked: prompter.dimRead; onTriggered: prompter.dimRead = !prompter.dimRead }
                }
            }
            Key { objectName: "prompterFull"; symbol: prompter.fullScreen ? "shrink" : "expand"; quiet: true; implicitWidth: 34
                hint: prompter.fullScreen ? "Salir de pantalla completa (F11)" : "Pantalla completa (F11)"; onClicked: prompter.fullScreenRequested(!prompter.fullScreen) }
            Rectangle { implicitWidth: 1; implicitHeight: 24; color: Theme.line; Layout.leftMargin: 4; Layout.rightMargin: 4 }
            Label {
                objectName: "prompterTime"
                text: prompter.totalWords ? "Quedan " + prompter.clock(prompter.leftSeconds) + " de " + prompter.clock(prompter.totalSeconds) : ""
                color: Theme.muted; font.pixelSize: 12; font.features: {"tnum": 1}; Layout.rightMargin: 4
            }
        }
    }
}
