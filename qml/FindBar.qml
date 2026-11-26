import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Buscar en la página (Ctrl+F) and, unfolded, Buscar y reemplazar (Ctrl+H), as in Google Docs. The window
// finds the matches (title included, ignoring case and accents unless «Aa» is on), draws them over the text
// and replaces them as one undoable step. Intro and Mayús+Intro (or F3) move between matches; Esc closes
// and leaves the current one selected in the page.
Rectangle {
    id: bar
    required property var workspace          // the window: findQuery, findCase, findMatches, findCurrent, locked…
    property real available: 800
    function focusQuery() { query.forceActiveFocus(); query.selectAll() }
    function focusReplacement() { replacement.forceActiveFocus(); replacement.selectAll() }
    // The query typed elsewhere (a selection when the bar opened) shows here too.
    Connections {
        target: bar.workspace
        function onFindQueryChanged() { if (query.text !== bar.workspace.findQuery) query.text = bar.workspace.findQuery }
    }

    width: Math.round(Math.min(480,available-32))
    implicitHeight: column.implicitHeight+16
    radius: Theme.radiusPanel
    color: Theme.surface
    border.color: Theme.line
    Accessible.role: Accessible.Dialog
    Accessible.name: workspace.replaceOpen ? "Buscar y reemplazar" : "Buscar en la página"
    Rectangle { z: -1; anchors.fill: parent; anchors.margins: -1; anchors.topMargin: 3; anchors.bottomMargin: -8; radius: Theme.radiusPanel+2; color: Theme.shadow }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

    component Field: TextField {
        id: field
        Layout.fillWidth: true; implicitHeight: 32
        selectByMouse: true; font.pixelSize: 13; leftPadding: 10; rightPadding: 10
        color: Theme.text; placeholderTextColor: Theme.faint
        background: Rectangle { radius: Theme.radiusButton; color: Theme.base; border.color: field.activeFocus ? Theme.focus : Theme.line }
    }
    ColumnLayout {
        id: column
        x: 8; y: 8; width: parent.width-16
        spacing: 6
        RowLayout {
            Layout.fillWidth: true; spacing: 4
            Glyph { name: "search"; font.pixelSize: 14; Layout.leftMargin: 4; Layout.rightMargin: 2 }
            Field {
                id: query; objectName: "findField"
                placeholderText: "Buscar en la página"
                onTextChanged: bar.workspace.findQuery = text
                Keys.onReturnPressed: function(event) { bar.workspace.findStep(event.modifiers & Qt.ShiftModifier ? -1 : 1) }
                Keys.onEnterPressed: function(event) { bar.workspace.findStep(event.modifiers & Qt.ShiftModifier ? -1 : 1) }
                Keys.onEscapePressed: bar.workspace.closeFind(true)
            }
            Label {
                objectName: "findCount"
                Layout.minimumWidth: 64; horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 12; font.features: {"tnum": 1}
                color: bar.workspace.findQuery && !bar.workspace.findMatches.length ? Theme.danger : Theme.muted
                text: bar.workspace.findMatches.length ? (bar.workspace.findCurrent+1) + " de " + bar.workspace.findMatches.length
                      : bar.workspace.findQuery ? "Sin resultados" : ""
            }
            UiButton { objectName: "findPrevious"; symbol: "up"; quiet: true; implicitWidth: 30; implicitHeight: 30; hint: "Anterior (Mayús+Intro)"
                enabled: bar.workspace.findMatches.length > 0; onClicked: bar.workspace.findStep(-1) }
            UiButton { objectName: "findNext"; symbol: "down"; quiet: true; implicitWidth: 30; implicitHeight: 30; hint: "Siguiente (Intro)"
                enabled: bar.workspace.findMatches.length > 0; onClicked: bar.workspace.findStep(1) }
            // «Aa»: match upper and lower case exactly (and accents).
            AbstractButton {
                id: caseButton; objectName: "findCase"
                implicitWidth: 32; implicitHeight: 30; hoverEnabled: true; focusPolicy: Qt.TabFocus
                checkable: true; checked: bar.workspace.findCase
                onToggled: bar.workspace.findCase = checked
                Accessible.name: "Coincidir mayúsculas, minúsculas y acentos"
                ToolTip.visible: hovered; ToolTip.delay: 450; ToolTip.text: "Coincidir mayúsculas, minúsculas y acentos"
                background: Rectangle { radius: 6; color: caseButton.checked ? Theme.accentSoft : caseButton.hovered ? Theme.hover : "transparent"
                    border.width: caseButton.checked ? 1 : 0; border.color: Theme.accentLine }
                contentItem: Text { text: "Aa"; font.pixelSize: 12; font.weight: Font.DemiBold; color: caseButton.checked ? Theme.text : Theme.muted
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            }
            UiButton { objectName: "findReplaceToggle"; symbol: "sync"; quiet: !bar.workspace.replaceOpen; implicitWidth: 30; implicitHeight: 30
                hint: bar.workspace.replaceOpen ? "Ocultar reemplazar" : "Reemplazar (Ctrl+H)"
                onClicked: { bar.workspace.replaceOpen = !bar.workspace.replaceOpen; if (bar.workspace.replaceOpen) Qt.callLater(bar.focusReplacement) } }
            UiButton { objectName: "findClose"; symbol: "close"; quiet: true; implicitWidth: 30; implicitHeight: 30; hint: "Cerrar (Esc)"
                onClicked: bar.workspace.closeFind(true) }
        }
        RowLayout {
            visible: bar.workspace.replaceOpen
            Layout.fillWidth: true; spacing: 6
            Item { implicitWidth: 22 }
            Field {
                id: replacement; objectName: "replaceField"
                placeholderText: "Reemplazar con"
                enabled: !bar.workspace.locked
                Keys.onReturnPressed: bar.workspace.replaceCurrent(text)
                Keys.onEnterPressed: bar.workspace.replaceCurrent(text)
                Keys.onEscapePressed: bar.workspace.closeFind(true)
            }
            UiButton { objectName: "replaceOne"; text: "Reemplazar"; implicitHeight: 32; font.pixelSize: 13
                enabled: !bar.workspace.locked && bar.workspace.findCurrent >= 0; onClicked: bar.workspace.replaceCurrent(replacement.text) }
            UiButton { objectName: "replaceAll"; text: "Todo"; implicitHeight: 32; font.pixelSize: 13; hint: "Reemplazar todas"
                enabled: !bar.workspace.locked && bar.workspace.findMatches.length > 0; onClicked: bar.workspace.replaceAll(replacement.text) }
        }
        Label {
            visible: bar.workspace.replaceOpen && bar.workspace.locked
            Layout.fillWidth: true; Layout.leftMargin: 28; wrapMode: Text.Wrap; color: Theme.muted; font.pixelSize: 12
            text: "En Modo lectura la página no cambia: solo se puede buscar."
        }
    }
}
