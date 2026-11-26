.pragma library
// Markdown written by the assistant as Flowen blocks, for «Insertar al final» of the page's AI panel:
// # headings, - lists, 1. numbered steps, - [ ] tasks, > quotes, ``` code, --- dividers and paragraphs.
// Inside a line, **bold**, *italic*, ~~strike~~ and `code` become spans with InlineEditor's styles.
// Nested items (two spaces per level) keep their indent, one level deeper than the item above at most.

var BOLD = 1, ITALIC = 2, STRIKE = 8, CODE = 16

// {text, spans}: the line without its marks, and one span per run of the same styles.
function inline(source) {
    var text = "", styles = [], open = {}, i = 0
    function mark(start, end, style) { for (var k = start; k < end; ++k) styles[k] = (styles[k] || 0) | style }
    while (i < source.length) {
        var c = source.charAt(i), two = source.substr(i, 2)
        if (c === "\\" && i + 1 < source.length && "*_`~\\#".indexOf(source.charAt(i + 1)) >= 0) {
            text += source.charAt(i + 1); i += 2; continue
        }
        if (c === "`") {
            var close = source.indexOf("`", i + 1)
            if (close > i + 1) {
                var from = text.length
                text += source.slice(i + 1, close)
                mark(from, text.length, CODE)
                i = close + 1; continue
            }
        }
        if (two === "**" || two === "__" || two === "~~") {
            var style = two === "~~" ? STRIKE : BOLD
            if (open[two] !== undefined) { mark(open[two], text.length, style); delete open[two] }
            else if (source.indexOf(two, i + 2) > i + 2) open[two] = text.length
            else text += two
            i += 2; continue
        }
        // *italic*, or _italic_ only at word edges (snake_case stays as it is).
        var edge = c === "_" ? (i === 0 || /[\s(\[«"]/.test(source.charAt(i - 1)) || open[c] !== undefined) : c === "*"
        if (edge && source.charAt(i + 1) !== c) {
            if (open[c] !== undefined) { mark(open[c], text.length, ITALIC); delete open[c]; i += 1; continue }
            if (source.indexOf(c, i + 1) > i + 1 && !/\s/.test(source.charAt(i + 1))) { open[c] = text.length; i += 1; continue }
        }
        text += c; i += 1
    }
    var spans = [], at = 0
    while (at < text.length) {
        var s = styles[at] || 0, end = at + 1
        while (end < text.length && (styles[end] || 0) === s) ++end
        if (s) spans.push({start: at, end: end, style: s})
        at = end
    }
    return {text: text, spans: spans}
}

// The blocks of a Markdown text, ready for Main.rowOf().
function blocks(markdown) {
    var out = [], code = null, previousIndent = -1
    var lines = String(markdown || "").replace(/\r/g, "").split("\n")
    for (var n = 0; n < lines.length; ++n) {
        var raw = lines[n]
        if (/^\s*```/.test(raw)) {
            if (code === null) code = []
            else { out.push({type: "code", text: code.join("\n").slice(0, 8000)}); code = null; previousIndent = 0 }
            continue
        }
        if (code !== null) { code.push(raw); continue }
        if (!raw.trim()) continue
        var lead = raw.match(/^\s*/)[0].replace(/\t/g, "  ").length
        var line = raw.trim(), m, b
        if ((m = line.match(/^(#{1,6})\s+(.*)$/))) b = {type: "heading", level: Math.min(3, m[1].length), text: m[2].replace(/\s+#+\s*$/, "")}
        else if ((m = line.match(/^[-*+]\s+\[([ xX])\]\s+(.*)$/))) b = {type: "task", checked: m[1] !== " ", text: m[2]}
        else if ((m = line.match(/^[-*+•]\s+(.*)$/))) b = {type: "list", text: m[1]}
        else if ((m = line.match(/^\d+[.)]\s+(.*)$/))) b = {type: "numbered", text: m[1]}
        else if ((m = line.match(/^>\s?(.*)$/))) b = {type: "quote", text: m[1]}
        else if (/^(-{3,}|\*{3,}|_{3,})$/.test(line)) { out.push({type: "divider", text: ""}); previousIndent = 0; continue }
        else b = {type: "paragraph", text: line}
        var parsed = inline(b.text)
        b.text = parsed.text.slice(0, 8000)
        var kept = parsed.spans.filter(function(s) { return s.start < b.text.length })
        if (kept.length) b.spans = kept.map(function(s) { return {start: s.start, end: Math.min(s.end, b.text.length), style: s.style} })
        var indent = b.type === "heading" ? 0 : Math.min(6, Math.floor(lead / 2), previousIndent + 1)
        if (indent > 0) b.indent = indent
        previousIndent = indent
        out.push(b)
    }
    if (code !== null && code.length) out.push({type: "code", text: code.join("\n").slice(0, 8000)})
    return out
}
