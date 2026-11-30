.pragma library
// The open page as a teleprompter script (Teleprompter.qml): one entry per block with words, its text as
// simple rich text (bold, italic, underline, strike and highlight from its spans, so emphasis cues stay),
// its list mark, and how many words it has (the reading pace is in words per minute).

var BOLD = 1, ITALIC = 2, UNDERLINE = 4, STRIKE = 8, HIGHLIGHT = 32

function escape(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;")
}

// A block's text with its styles; `highlight` is the colour behind highlighted words.
function html(text, spans, highlight) {
    var sorted = (spans || []).slice().sort(function(a, b) { return a.start - b.start })
    var out = "", at = 0
    for (var i = 0; i < sorted.length; ++i) {
        var s = sorted[i], style = s.style || 0
        if (s.start < at || s.end <= s.start) continue
        out += escape(text.slice(at, s.start))
        var inner = escape(text.slice(s.start, s.end))
        if (style & HIGHLIGHT) inner = '<span style="background-color:' + highlight + '">' + inner + "</span>"
        if (style & STRIKE) inner = "<s>" + inner + "</s>"
        if (style & UNDERLINE) inner = "<u>" + inner + "</u>"
        if (style & ITALIC) inner = "<i>" + inner + "</i>"
        if (style & BOLD) inner = "<b>" + inner + "</b>"
        out += inner
        at = s.end
    }
    return (out + escape(text.slice(at))).replace(/\n/g, "<br>")
}

function words(text) {
    var found = String(text || "").match(/\S+/g)
    return found ? found.length : 0
}

// blocks: Main.draft(); numbers: the number of each numbered block (Main.outline). Photos go without
// their picture: only a caption, if any, is read. Dividers stay as a pause between parts.
function script(title, blocks, numbers, highlight) {
    var out = []
    if (title && title.trim()) out.push({index: -1, kind: "title", level: 0, indent: 0, html: escape(title.trim()), words: words(title)})
    for (var i = 0; i < blocks.length; ++i) {
        var b = blocks[i]
        if (b.type === "divider") { out.push({index: i, kind: "divider", level: 0, indent: 0, html: "", words: 0}); continue }
        var text = b.text || ""
        if (!text.trim()) continue
        var lead = b.type === "list" ? "•  " : b.type === "numbered" ? (numbers[i] || 1) + ".  "
                 : b.type === "task" ? (b.checked ? "☑  " : "☐  ") : ""
        out.push({index: i, kind: b.type, level: b.level || 0, indent: b.indent || 0,
                  html: escape(lead) + (b.type === "image" ? "<i>" + escape(text) + "</i>" : html(text, b.spans, highlight)),
                  words: words(text)})
    }
    return out
}
