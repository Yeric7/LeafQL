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

    static func fallback(_ data: Data) -> String {
        let text = String(decoding: data.prefix(65536), as: UTF8.self)
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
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
        guard let html = leaf_render(text, text.utf8.count) else { return fallback(data) }
        defer { free(html) }
        guard strlen(html) <= 8 * 1024 * 1024 else { return fallback(data) }
        return page(String(cString: html))
    }

    static func page(_ body: String) -> String {
        """
        <!doctype html><html><head><meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'">
        <style>
        :root{color-scheme:light dark;--line:#8885;--wash:#8881}
        body{font:16px/1.55 -apple-system,sans-serif;margin:auto;max-width:76ch;padding:clamp(12px,4vw,40px);overflow-wrap:anywhere}
        body>:first-child{margin-top:0}h1,h2,h3{line-height:1.22;letter-spacing:-.02em}
        h1{font-size:28px}h2{font-size:23px;margin-top:1.6em}h3{font-size:19px}
        blockquote{border-left:3px solid #619e89;padding-left:1em;margin-inline:0}
        code{font:14px/1.5 ui-monospace,Menlo,monospace;background:var(--wash);padding:.15em .3em;border-radius:4px}
        pre,table{overflow:auto;display:block}pre{background:var(--wash);padding:1em;border-radius:9px}
        pre code{background:none;padding:0}table{border-collapse:collapse}td,th{padding:.4em .8em;border:1px solid var(--line)}
        th{background:var(--wash)}hr{border:0;border-top:1px solid var(--line)}ul,ol{padding-left:1.5em}
        </style></head><body>\(body)</body></html>
        """
    }
}
