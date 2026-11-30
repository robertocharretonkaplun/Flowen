import QtQuick
import QtQuick.Controls.Basic
import Flowen

MenuBar {
    id: bar
    required property var workspace
    readonly property var target: workspace.settingsShown ? null : workspace.textTarget
    readonly property bool live: !workspace.settingsShown && !!workspace.currentId && !workspace.deleted
    // Modo lectura keeps the page as it is.
    readonly property bool writable: live && !workspace.reading
    // A page is open (search works in Modo lectura too), and some text is selected to change its case.
    readonly property bool page: !workspace.settingsShown && !!workspace.currentId
    readonly property bool caseReady: page && !workspace.locked && !!target && !!target.selectedText
    implicitHeight: 30
    // The teleprompter takes the whole window.
    visible: !workspace.prompterOpen
    leftPadding: 7
    spacing: 0
    background: Rectangle { color: Theme.base; Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.hover } }
    delegate: MenuBarItem {
        id: item
        implicitHeight: 29; leftPadding: 11; rightPadding: 11
        contentItem: Text { text: item.text.replace("&",""); font.pixelSize: 13; color: Theme.textSoft; verticalAlignment: Text.AlignVCenter }
        background: Rectangle { radius: 4; color: item.highlighted ? Theme.pressed : "transparent" }
    }
    UiMenu {
        title: "&Archivo"
        UiMenuItem { glyph: "newPage"; action: Action { text: "Nueva página"; shortcut: StandardKey.New; onTriggered: bar.workspace.newPage(null) } }
        UiMenuItem { glyph: "newPage"; text: "Nueva subpágina"; enabled: bar.live; onTriggered: bar.workspace.newPage(bar.workspace.currentId) }
        UiMenuItem { glyph: "save"; action: Action { text: "Guardar"; shortcut: StandardKey.Save; enabled: bar.live; onTriggered: bar.workspace.flush() } }
        UiMenuSeparator {}
        UiMenuItem { glyph: "download"; action: Action { text: "Guardar como…"; shortcut: StandardKey.SaveAs; enabled: bar.live; onTriggered: bar.workspace.requestFile("export") } }
        UiMenuItem { glyph: "archive"; text: "Copia de seguridad…"; onTriggered: bar.workspace.requestFile("backup") }
        UiMenuItem { glyph: "trash"; danger: true; text: "Enviar a la papelera"; enabled: bar.live; onTriggered: bar.workspace.openTrashConfirmation() }
        UiMenuSeparator {}
        UiMenuItem { glyph: "close"; text: "Salir"; onTriggered: bar.workspace.close() }
    }
    UiMenu {
        title: "&Edición"
        UiMenuItem { text: "Deshacer    Ctrl+Z"; enabled: !!bar.target && (bar.target.canUndo || (bar.workspace.editIndex >= 0 && bar.workspace.undoDepth > 0)) && !bar.target.readOnly; onTriggered: bar.workspace.textCommand("undo") }
        UiMenuItem { text: "Rehacer    Ctrl+Y"; enabled: !!bar.target && (bar.target.canRedo || (bar.workspace.editIndex >= 0 && bar.workspace.redoDepth > 0)) && !bar.target.readOnly; onTriggered: bar.workspace.textCommand("redo") }
        UiMenuSeparator {}
        UiMenuItem { text: "Cortar    Ctrl+X"; enabled: !!bar.target && !!bar.target.selectedText && !bar.target.readOnly; onTriggered: bar.workspace.textCommand("cut") }
        UiMenuItem { glyph: "copy"; text: "Copiar    Ctrl+C"; enabled: !!bar.target && !!bar.target.selectedText; onTriggered: bar.workspace.textCommand("copy") }
        UiMenuItem { text: "Pegar    Ctrl+V"; enabled: !!bar.target && (bar.target.canPaste || (backend.clipboardPhoto && bar.workspace.editIndex >= 0)) && !bar.target.readOnly; onTriggered: bar.workspace.textCommand("paste") }
        UiMenuItem { text: "Seleccionar todo    Ctrl+A"; enabled: !!bar.target; onTriggered: bar.workspace.textCommand("selectAll") }
        UiMenuSeparator {}
        UiMenuItem { objectName: "menuFind"; glyph: "search"; text: "Buscar en la página    Ctrl+F"; enabled: bar.page; onTriggered: bar.workspace.openFind(false) }
        UiMenuItem { objectName: "menuReplace"; glyph: "sync"; text: "Buscar y reemplazar    Ctrl+H"; enabled: bar.page; onTriggered: bar.workspace.openFind(true) }
        UiMenuSeparator {}
        UiMenuItem { glyph: "photo"; text: "Insertar foto…"; enabled: bar.writable; onTriggered: bar.workspace.choosePhoto() }
        UiMenuItem { glyph: "sparkles"; text: "Crear con IA…    Ctrl+J"; enabled: bar.writable; onTriggered: bar.workspace.openComposer(-2) }
        UiMenuItem { glyph: "sparkles"; action: Action { text: "Editar con IA…"; shortcut: "Ctrl+Shift+I"; enabled: bar.workspace.canEditSelection; onTriggered: bar.workspace.openWriting() } }
        UiMenuItem { glyph: "sparkles"; text: "IA de la página…    Ctrl+Shift+A"; enabled: bar.live; onTriggered: bar.workspace.assistOpen = true }
        UiMenuSeparator {}
        UiMenuItem { glyph: "plug"; action: Action { text: "Conectores"; shortcut: "Ctrl+,"; onTriggered: bar.workspace.openConnection() } }
    }
    // Formato, as in Google Docs: the selected text, the paragraph being edited (its style, alignment and
    // list), the page's line spacing and its print layout. Keys shown are labels: the editor handles them.
    UiMenu {
        objectName: "formatMenu"
        title: "F&ormato"
        UiMenu {
            title: "Texto"; glyph: "bold"
            enabled: bar.workspace.canFormat
            UiMenuItem { glyph: "bold"; text: "Negrita    Ctrl+B"; onTriggered: bar.workspace.format(InlineEditor.Bold) }
            UiMenuItem { glyph: "italic"; text: "Cursiva    Ctrl+I"; onTriggered: bar.workspace.format(InlineEditor.Italic) }
            UiMenuItem { glyph: "underline"; text: "Subrayado    Ctrl+U"; onTriggered: bar.workspace.format(InlineEditor.Underline) }
            UiMenuItem { glyph: "strike"; text: "Tachado    Ctrl+Shift+X"; onTriggered: bar.workspace.format(InlineEditor.Strike) }
            UiMenuItem { glyph: "code"; text: "Código en línea    Ctrl+E"; onTriggered: bar.workspace.format(InlineEditor.Code) }
            UiMenuItem { glyph: "highlight"; text: "Resaltar    Ctrl+Shift+H"; onTriggered: bar.workspace.format(InlineEditor.Highlight) }
            UiMenuItem { text: "Superíndice"; onTriggered: bar.workspace.format(InlineEditor.Superscript) }
            UiMenuSeparator {}
            UiMenuItem { glyph: "link"; text: "Enlace…    Ctrl+K"; onTriggered: bar.workspace.editLink() }
        }
        UiMenu {
            title: "Mayúsculas y minúsculas"; glyph: "text"
            enabled: bar.caseReady
            UiMenuItem { objectName: "caseLower"; text: "minúsculas"; onTriggered: bar.workspace.changeCase("lower") }
            UiMenuItem { objectName: "caseUpper"; text: "MAYÚSCULAS"; onTriggered: bar.workspace.changeCase("upper") }
            UiMenuItem { objectName: "caseTitle"; text: "Tipo Título"; onTriggered: bar.workspace.changeCase("title") }
        }
        UiMenu {
            title: "Estilos de párrafo"; glyph: "heading"
            enabled: bar.workspace.blockReady
            UiMenuItem { text: "Texto normal"; marked: bar.workspace.blockKind === "paragraph"; onTriggered: bar.workspace.paragraphStyle("paragraph") }
            UiMenuItem { text: "Encabezado 1"; marked: bar.workspace.blockKind === "heading" && bar.workspace.blockLevel === 1; onTriggered: bar.workspace.paragraphStyle("heading1") }
            UiMenuItem { text: "Encabezado 2"; marked: bar.workspace.blockKind === "heading" && bar.workspace.blockLevel === 2; onTriggered: bar.workspace.paragraphStyle("heading2") }
            UiMenuItem { text: "Encabezado 3"; marked: bar.workspace.blockKind === "heading" && bar.workspace.blockLevel === 3; onTriggered: bar.workspace.paragraphStyle("heading3") }
            UiMenuSeparator {}
            UiMenuItem { glyph: "quote"; text: "Cita"; marked: bar.workspace.blockKind === "quote"; onTriggered: bar.workspace.paragraphStyle("quote") }
            UiMenuItem { glyph: "callout"; text: "Nota destacada"; marked: bar.workspace.blockKind === "callout"; onTriggered: bar.workspace.paragraphStyle("callout") }
            UiMenuItem { glyph: "code"; text: "Bloque de código"; marked: bar.workspace.blockKind === "code"; onTriggered: bar.workspace.paragraphStyle("code") }
            UiMenuItem { glyph: "toggle"; text: "Desplegable"; marked: bar.workspace.blockKind === "toggle"; onTriggered: bar.workspace.paragraphStyle("toggle") }
        }
        UiMenu {
            title: "Alinear y aplicar sangría"; glyph: "indent"
            enabled: bar.workspace.blockReady
            UiMenuItem { text: "Izquierda"; marked: bar.workspace.blockAlign === "" || bar.workspace.blockAlign === "left"; onTriggered: bar.workspace.alignBlock("") }
            UiMenuItem { text: "Centro"; marked: bar.workspace.blockAlign === "center"; onTriggered: bar.workspace.alignBlock("center") }
            UiMenuItem { text: "Derecha"; marked: bar.workspace.blockAlign === "right"; onTriggered: bar.workspace.alignBlock("right") }
            UiMenuItem { text: "Justificado"; marked: bar.workspace.blockAlign === "justify"; enabled: bar.workspace.blockKind !== "image"; onTriggered: bar.workspace.alignBlock("justify") }
            UiMenuSeparator {}
            UiMenuItem { glyph: "indent"; text: "Aumentar sangría    Tab"; onTriggered: bar.workspace.indentBlock(1) }
            UiMenuItem { glyph: "outdent"; text: "Reducir sangría    Shift+Tab"; onTriggered: bar.workspace.indentBlock(-1) }
        }
        UiMenu {
            objectName: "spacingMenu"
            title: "Interlineado"; glyph: "list"
            enabled: bar.writable
            UiMenuItem { objectName: "spacing-1"; text: "Sencillo"; marked: bar.workspace.pageSpacing === "1"; onTriggered: bar.workspace.setLineSpacing("1") }
            UiMenuItem { objectName: "spacing-1.15"; text: "1,15"; marked: bar.workspace.pageSpacing === "1.15"; onTriggered: bar.workspace.setLineSpacing("1.15") }
            UiMenuItem { objectName: "spacing-1.5"; text: "1,5"; marked: bar.workspace.pageSpacing === "1.5"; onTriggered: bar.workspace.setLineSpacing("1.5") }
            UiMenuItem { objectName: "spacing-2"; text: "Doble"; marked: bar.workspace.pageSpacing === "2"; onTriggered: bar.workspace.setLineSpacing("2") }
        }
        UiMenu {
            title: "Viñetas y numeración"; glyph: "list"
            enabled: bar.workspace.blockReady
            UiMenuItem { glyph: "list"; text: "Lista con viñetas"; marked: bar.workspace.blockKind === "list"; onTriggered: bar.workspace.paragraphStyle("list") }
            UiMenuItem { glyph: "numbered"; text: "Lista numerada"; marked: bar.workspace.blockKind === "numbered"; onTriggered: bar.workspace.paragraphStyle("numbered") }
            UiMenuItem { glyph: "task"; text: "Lista de tareas"; marked: bar.workspace.blockKind === "task"; onTriggered: bar.workspace.paragraphStyle("task") }
        }
        UiMenuSeparator {}
        UiMenuItem { glyph: "page"; text: "Diseño de página    Ctrl+Shift+D"; marked: bar.workspace.paged; enabled: bar.page
            onTriggered: bar.workspace.setViewMode(bar.workspace.paged ? "edit" : "page") }
        UiMenu {
            title: "Orientación de la página"; glyph: "page"
            UiMenuItem { text: "Vertical"; marked: bar.workspace.orientation === "portrait"; onTriggered: bar.workspace.setOrientation("portrait") }
            UiMenuItem { text: "Horizontal"; marked: bar.workspace.orientation === "landscape"; onTriggered: bar.workspace.setOrientation("landscape") }
        }
        UiMenuItem { text: "Números de página"; marked: bar.workspace.pageNumbers; onTriggered: bar.workspace.setPageNumbers(!bar.workspace.pageNumbers) }
        UiMenuItem { text: "Título en el encabezado"; marked: bar.workspace.titleHeader; onTriggered: bar.workspace.setTitleHeader(!bar.workspace.titleHeader) }
        UiMenuSeparator {}
        UiMenuItem { objectName: "clearFormat"; glyph: "close"; text: "Borrar formato    Ctrl+Espacio"; enabled: bar.workspace.canFormat || bar.workspace.blockReady
            onTriggered: bar.workspace.clearFormat() }
    }
    UiMenu {
        title: "&Ver"
        UiMenuItem { glyph: "panel"; action: Action { text: "Barra lateral"; checkable: true; checked: bar.workspace.sidebarShown; shortcut: "Ctrl+\\";
                onTriggered: bar.workspace.sidebarShown = !bar.workspace.sidebarShown } }
        UiMenuItem { glyph: "search"; action: Action { text: "Buscar páginas"; shortcut: "Ctrl+K"; onTriggered: bar.workspace.focusSearch() } }
        UiMenuItem { glyph: "sparkles"; action: Action { text: "Preguntar a Flowen"; shortcut: "Ctrl+Shift+P"; onTriggered: bar.workspace.openAsk() } }
        UiMenuItem { glyph: "history"; text: "Historial de revisiones…"; enabled: bar.live; onTriggered: bar.workspace.openHistory() }
        UiMenuItem { glyph: "trash"; text: "Papelera"; onTriggered: bar.workspace.browseTrash(true) }
        UiMenuSeparator {}
        // How the page is shown, as the view buttons of the top bar.
        UiMenuItem { objectName: "menuViewEdit"; glyph: "edit"; marked: bar.workspace.viewMode === "edit"
            action: Action { text: "Edición"; shortcut: "Ctrl+Shift+E"; onTriggered: bar.workspace.setViewMode("edit") } }
        UiMenuItem { objectName: "menuViewRead"; glyph: "book"; marked: bar.workspace.viewMode === "read"
            action: Action { text: "Modo lectura"; shortcut: "Ctrl+Shift+R"; onTriggered: bar.workspace.setViewMode("read") } }
        UiMenuItem { objectName: "menuViewPage"; glyph: "page"; marked: bar.workspace.viewMode === "page"
            action: Action { text: "Diseño de página"; shortcut: "Ctrl+Shift+D"; onTriggered: bar.workspace.setViewMode("page") } }
        UiMenuItem { objectName: "menuPrompter"; glyph: "video"; enabled: bar.page
            action: Action { text: "Teleprompter"; shortcut: "Ctrl+Shift+T"; onTriggered: bar.workspace.openPrompter() } }
        PaperMenu { workspace: bar.workspace }
        UiMenuSeparator {}
        // Flowen's identity in its two versions, the usual Claro and Oscuro, or those as Windows is.
        // Ctrl+Shift+L flips between the light and dark version of the current look, as in Notion.
        UiMenu {
            title: "Tema"; glyph: "palette"
            ActionGroup { id: themes; exclusive: true }
            UiMenuItem { action: Action { text: "Flowen oscuro"; checkable: true; checked: backend.theme === "dark"; ActionGroup.group: themes; onTriggered: backend.theme = "dark" } }
            UiMenuItem { action: Action { text: "Flowen claro"; checkable: true; checked: backend.theme === "light"; ActionGroup.group: themes; onTriggered: backend.theme = "light" } }
            UiMenuSeparator {}
            UiMenuItem { action: Action { text: "Claro"; checkable: true; checked: backend.theme === "white"; ActionGroup.group: themes; onTriggered: backend.theme = "white" } }
            UiMenuItem { action: Action { text: "Oscuro"; checkable: true; checked: backend.theme === "black"; ActionGroup.group: themes; onTriggered: backend.theme = "black" } }
            UiMenuItem { action: Action { text: "Según Windows"; checkable: true; checked: backend.theme === "system"; ActionGroup.group: themes; onTriggered: backend.theme = "system" } }
        }
        UiMenuItem { action: Action {
                readonly property var flip: ({dark: "light", light: "dark", white: "black", black: "white"})
                readonly property var names: ({dark: "Flowen oscuro", light: "Flowen claro", white: "Claro", black: "Oscuro"})
                text: "Cambiar a " + names[flip[Theme.scheme]]; shortcut: "Ctrl+Shift+L"
                onTriggered: backend.theme = flip[Theme.scheme] } }
        UiMenuSeparator {}
        UiMenuItem { glyph: "plug"; text: "Conectores"; onTriggered: bar.workspace.openConnection() }
    }
    UiMenu {
        title: "Ay&uda"
        UiMenuItem { glyph: "help"; text: "Guía y atajos…"; onTriggered: bar.workspace.openHelp() }
        UiMenuItem { glyph: "plug"; text: "Conectores…"; onTriggered: bar.workspace.openConnection() }
        UiMenuSeparator {}
        UiMenuItem { glyph: "book"; text: "Documentación"; onTriggered: Qt.openUrlExternally("https://robertocharretonkaplun.github.io/Flowen/") }
        UiMenuItem { glyph: "code"; text: "Código en GitHub"; onTriggered: Qt.openUrlExternally("https://github.com/robertocharretonkaplun/Flowen") }
        UiMenuItem { glyph: "globe"; text: "Attribute Overload"; onTriggered: Qt.openUrlExternally("https://www.attributeoverload.com") }
        UiMenuSeparator {}
        UiMenuItem { glyph: "bulb"; text: "Acerca de Flowen"; onTriggered: bar.workspace.openAbout() }
    }
}
