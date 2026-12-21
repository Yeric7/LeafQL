import Foundation

enum Preview {
    static let limit = 2 * 1024 * 1024

    static func read(_ url: URL) -> String {
        do {
            guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
                return page("File unavailable")
            }
            let file = try FileHandle(forReadingFrom: url)
            defer { try? file.close() }
            var data = Data()
            while data.count <= limit {
                guard let chunk = try file.read(upToCount: min(65536, limit + 1 - data.count)),
                      !chunk.isEmpty else { break }
                data.append(chunk)
            }
            return render(data)
        } catch { return page("File unavailable") }
    }

    static func escape(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    static func fallback(_ data: Data) -> String {
        let text = escape(String(decoding: data.prefix(65536), as: UTF8.self))
        return page("<p>Limited preview · first 64 KiB at most</p><pre>\(text)</pre>")
    }

    static func render(_ data: Data) -> String {
        guard data.count <= limit else { return fallback(data) }
        guard !data.contains(0), var text = String(data: data, encoding: .utf8) else {
            return page("Expected a UTF-8 Markdown file.")
        }
        if text.first == "\u{FEFF}" { text.removeFirst() }
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return page("Empty Markdown file")
        }
        text = text.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        var metadata = ""
        if text.hasPrefix("---\n"),
           let end = text.range(of: "\n---\n", range: text.index(text.startIndex, offsetBy: 4)..<text.endIndex),
           text[..<end.upperBound].utf8.count <= 8192 {
            let header = String(text[..<end.lowerBound].dropFirst(4))
            if header.range(of: #"(?m)^[\w.-]+:[ \t]"#, options: .regularExpression) != nil {
                metadata = "<aside>\(escape(header))</aside>"
                text.removeSubrange(..<end.upperBound)
            }
        }
        guard let html = leaf_render(text, text.utf8.count) else { return fallback(data) }
        defer { free(html) }
        guard strlen(html) <= 8 * 1024 * 1024 else { return fallback(data) }
        let body = navigation(highlight(styleBlocks(String(cString: html))))
        guard body.utf8.count <= 8 * 1024 * 1024 else { return fallback(data) }
        return page(metadata + body)
    }

    // Only match markup emitted by cmark. Raw HTML and fenced examples are escaped.
    static func styleBlocks(_ html: String) -> String {
        var result = html
        if html.contains("[!") {
            for label in ["Note", "Tip", "Important", "Warning", "Caution"] {
                let prefix = "<blockquote>\n<p>[!\(label.uppercased())]"
                let heading = "<blockquote class=\"alert \(label.lowercased())\"><strong>\(label)</strong>"
                result = result.replacingOccurrences(of: prefix + "\n", with: heading + "<p>")
                    .replacingOccurrences(of: prefix + "</p>", with: heading)
            }
        }
        return result.replacingOccurrences(
            of: #"<pre><code class="language-([a-zA-Z0-9_+#.-]{1,24})">"#,
            with: #"<pre><span class="lang">$1</span><code class="language-$1">"#,
            options: .regularExpression)

    }

    static func page(_ body: String) -> String {
        """
        <!doctype html><html><head><meta charset="utf-8">
        <meta name="referrer" content="no-referrer"><meta http-equiv="x-dns-prefetch-control" content="off">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'">
        <style>
        :root{color-scheme:light dark;--paper:#fff;--ink:#302f2c;--muted:#696762;--accent:#24705d;
          --line:#e7e6e3;--wash:#f5f5f3;--code:#ac3d39}
        @media(prefers-color-scheme:dark){
          :root{--paper:#191919;--ink:#eae9e6;--muted:#afb6b6;--accent:#85d6ba;
            --line:#383838;--wash:#262626;--code:#ff9690}
        }
        html{background:var(--paper);color:var(--ink)}
        body{font:16px/1.58 -apple-system,sans-serif;margin:auto;max-width:72ch;
          padding:clamp(14px,5vw,44px);overflow-wrap:anywhere}
        body>:first-child,aside+h1{margin-top:0}
        aside{white-space:pre-wrap;font:13px/1.5 ui-monospace,Menlo,monospace;color:var(--muted);margin-bottom:12px}
        h1,h2,h3,h4,h5,h6{line-height:1.2;letter-spacing:-.025em;margin:1.35em 0 .55em;text-wrap:balance}
        h1{font-size:clamp(26px,4.4vw,34px)}h2{font-size:23px}h3{font-size:19px}
        p,ul,ol,table,pre,blockquote{margin:0 0 1.1em}
        a{color:inherit;text-decoration:underline;text-underline-offset:.2em;text-decoration-color:var(--accent);font-weight:600}
        a:hover,a:focus-visible{color:var(--accent)}
        a[href^="http" i]::after{content:" ↗";font-size:.75em;color:var(--accent)}
        .link{font-weight:500}
        .outline{margin:0 0 1.4em;color:var(--muted);font-size:14px}
        summary{cursor:pointer;font-weight:600}
        nav{border-left:1px solid var(--line);margin:.65em 0;padding-left:1em}
        nav a{display:block;padding:3px 0;font-weight:500;text-decoration:none}
        nav .depth-3{padding-left:1.2em}
        :target{scroll-margin-top:1em;color:var(--accent)}
        .footnotes,footer{font-size:14px;color:var(--muted);border-top:1px solid var(--line);margin-top:2em;padding-top:1em}
        .footnote-ref a,.footnote-backref,footer a{text-decoration:none;color:var(--accent)}
        .tok1{color:var(--muted);font-style:italic}.tok2{color:var(--accent)}.tok3{color:var(--code)}
        .tok4{color:#7640a4;font-weight:600}
        @media(prefers-color-scheme:dark){.tok4{color:#d3adff}}
        .destination{font-size:.86em;font-weight:400;color:var(--muted)}
        .image{font-size:.9em;color:var(--muted)}
        blockquote{border-left:3px solid var(--ink);padding:2px 0 2px 16px}
        :not(pre)>code{color:var(--code)}
        blockquote p{margin:0}blockquote p+p{margin-top:.35em}
        .alert{border-radius:0 8px 8px 0;padding:12px 18px;--tone:#3375c5;border-color:var(--tone);background:color-mix(in srgb,var(--tone) 8%,var(--paper))}
        .tip{--tone:var(--accent)}.warning{--tone:#aa6600}.important{--tone:#8453bc}.caution{--tone:#cb4147}
        .alert>strong{display:block;margin-bottom:3px;font-size:14px;color:color-mix(in srgb,var(--tone) 68%,var(--ink))}
        .alert>:last-child{margin-bottom:0}
        .lang{display:block;font:600 11px -apple-system,sans-serif;letter-spacing:.09em;text-transform:uppercase;
          color:var(--muted);margin-bottom:10px}
        code{font:14px/1.55 ui-monospace,Menlo,monospace;background:var(--wash);padding:.15em .35em;border-radius:4px}
        pre,table{overflow:auto;display:block}
        pre{background:var(--wash);padding:14px 18px;border-radius:10px;white-space:pre-wrap;tab-size:4}
        pre code{background:none;padding:0}
        table{width:fit-content;max-width:100%;border-spacing:0;border:1px solid var(--line);border-radius:9px;
          font-size:15px;font-variant-numeric:tabular-nums;box-sizing:border-box}
        td,th{padding:.5em 1em}td{border-top:1px solid var(--line)}
        th{background:var(--wash);font-weight:600}th:not([align]){text-align:left}
        hr{border:0;border-top:1px solid var(--line);margin:1.6em 0}
        ul,ol{padding-left:1.45em}li::marker{color:var(--ink)}li+li{margin-top:.15em}
        li ul,li ol{margin:.15em 0}del{color:var(--muted)}
        li:has(>input[type=checkbox]:first-child){list-style:none}
        li:has(>input:checked){color:var(--muted)}
        li:has(>input:checked)>:is(ul,ol){color:var(--ink)}
        input[type=checkbox]{appearance:none;width:15px;height:15px;border:1.5px solid var(--muted);
          border-radius:4px;vertical-align:-2px;margin:0 5px 0 -22px;opacity:1}
        input:checked{background:var(--accent);border-color:var(--accent)}
        input:checked:after{content:"";display:block;width:4px;height:8px;border:solid var(--paper);
          border-width:0 2px 2px 0;transform:translate(4px,0) rotate(45deg)}
        @media(max-width:420px){body{font-size:15px}td,th{padding:.4em .55em}pre{padding:10px}}
        </style></head><body>\(body)</body></html>
        """
    }
}
