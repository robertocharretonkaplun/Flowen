import QtQuick
import QtQuick.Controls.Basic

// The sheet of Diseño de página and of PDF files: its size and margins, as Word's Disposición menu.
// Used on its own (the paper button of the top bar) and as a submenu of Ver.
UiMenu {
    id: menu
    required property var workspace
    title: "Papel y márgenes"
    glyph: "page"
    minWidth: 300
    UiMenuItem { objectName: "paper-letter"; text: "Carta    21,6 × 27,9 cm"; marked: menu.workspace.paper === "letter"; onTriggered: menu.workspace.setPaper("letter") }
    UiMenuItem { objectName: "paper-a4"; text: "A4    21 × 29,7 cm"; marked: menu.workspace.paper === "a4"; onTriggered: menu.workspace.setPaper("a4") }
    UiMenuSeparator {}
    UiMenuItem { objectName: "margins-normal"; text: "Márgenes normales    2,54 cm"; marked: menu.workspace.margins === "normal"; onTriggered: menu.workspace.setMargins("normal") }
    UiMenuItem { objectName: "margins-narrow"; text: "Márgenes estrechos    1,27 cm"; marked: menu.workspace.margins === "narrow"; onTriggered: menu.workspace.setMargins("narrow") }
    UiMenuItem { objectName: "margins-wide"; text: "Márgenes anchos    5,08 cm"; marked: menu.workspace.margins === "wide"; onTriggered: menu.workspace.setMargins("wide") }
    UiMenuSeparator {}
    UiMenuItem { objectName: "orientation-portrait"; text: "Vertical"; marked: menu.workspace.orientation === "portrait"; onTriggered: menu.workspace.setOrientation("portrait") }
    UiMenuItem { objectName: "orientation-landscape"; text: "Horizontal"; marked: menu.workspace.orientation === "landscape"; onTriggered: menu.workspace.setOrientation("landscape") }
    UiMenuSeparator {}
    UiMenuItem { objectName: "pageNumbersItem"; text: "Números de página"; marked: menu.workspace.pageNumbers; onTriggered: menu.workspace.setPageNumbers(!menu.workspace.pageNumbers) }
    UiMenuItem { objectName: "pageHeaderItem"; text: "Título en el encabezado"; marked: menu.workspace.titleHeader; onTriggered: menu.workspace.setTitleHeader(!menu.workspace.titleHeader) }
}
