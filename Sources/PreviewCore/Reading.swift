import Foundation

extension Preview {
    // Operate only on the fixed tags emitted by cmark. Document HTML has already
    // been escaped. Preserve inline formatting in headings, but not in the outline.
    static func navigation(_ html: String) -> String {
        let source = html as NSString
        let pattern = try! NSRegularExpression(pattern: #"<h([1-6])>(.*?)</h\1>"#, options: .dotMatchesLineSeparators)
        var used = Set<String>()
        var counters = [String: Int]()
        var entries = [String]()
        var cursor = 0
        var output = ""
        pattern.enumerateMatches(in: html, range: NSRange(location: 0, length: source.length)) { match, _, stop in
            guard let match else { return }
            if used.count == 2048 { stop.pointee = true; return }
            let level = source.substring(with: match.range(at: 1))
            let title = source.substring(with: match.range(at: 2))
                .replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let slug = title.lowercased()
                .replacingOccurrences(of: #"&(?:amp|lt|gt|quot|#39);"#, with: "", options: .regularExpression)
                .replacingOccurrences(of: #"[^\p{L}\p{M}\p{N}_\s-]"#, with: "", options: .regularExpression)
                .replacingOccurrences(of: #"\s+"#, with: "-", options: .regularExpression)
            let base = slug.isEmpty ? "section" : String(slug.prefix(200))
            var id = base
            while !used.insert(id).inserted {
                counters[base, default: 0] += 1
                id = "\(base)-\(counters[base]!)"
            }
            output += source.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            output += "<h\(level) id=\"\(id)\">"
            cursor = match.range(at: 2).location
            if level <= "3", !title.isEmpty, entries.count < 100 {
                entries.append("<a class=\"depth-\(level)\" href=\"#\(id)\">\(title.prefix(160))</a>")
            }
        }
        output += source.substring(from: cursor)
        if entries.count >= 4 {
            let contents = "<details class=\"outline\"><summary>On this page</summary><nav>" +
                entries.joined() + "</nav></details>"
            if output.hasPrefix("<h1 "), let end = output.range(of: "</h1>") {
                output.insert(contentsOf: contents, at: end.upperBound)
            } else {
                output = contents + output
            }
            output += "<footer><a href=\"#\">↑ Back to top</a></footer>"
        }
        return output
    }

    // Lightweight highlighting for common fenced snippets. Never interpret
    // the source as HTML and skip expensive work on very large code blocks.
    static func highlight(_ html: String) -> String {
        let blocks = try! NSRegularExpression(pattern: #"<code class="language-([\w+#.-]{1,24})">([^<]*)</code>"#)
        let source = html as NSString
        var output = ""
        var cursor = 0
        var remaining = 128 * 1024
        blocks.enumerateMatches(in: html, range: NSRange(location: 0, length: source.length)) { match, _, stop in
            guard let match else { return }
            let range = match.range(at: 2)
            guard range.length <= min(remaining, 32768) else { return }
            let language = source.substring(with: match.range(at: 1)).lowercased()
            let comment: String
            switch language {
            case "python", "py", "sh", "bash", "zsh", "ruby", "yaml", "yml": comment = "#.*"
            case "swift", "js", "jsx", "ts", "tsx", "javascript", "typescript", "go", "rust", "java", "c", "cpp", "json": comment = "//.*"
            case "sql": comment = "--.*"
            default: return
            }
            remaining -= range.length
            let input = source.substring(with: range)
            let tokens = try! NSRegularExpression(pattern:
                "(" + comment + ")" + #"|(&quot;(?:(?!&quot;)[^\r\n])*&quot;|'[^'\r\n]*')|\b(\d+(?:\.\d+)?)\b|\b(let|var|func|struct|class|import|from|export|const|function|async|await|return|if|else|guard|for|in|while|switch|case|def|public|private|true|false|nil|null|try|catch|throw|enum|type|interface|fn|use|SELECT|FROM|WHERE|ORDER|BY|JOIN|AS|AND|OR|LIMIT)\b"#)
            let snippet = input as NSString
            var index = 0
            output += source.substring(with: NSRange(location: cursor, length: range.location - cursor))
            tokens.enumerateMatches(in: input, range: NSRange(location: 0, length: snippet.length)) { token, _, _ in
                guard let token else { return }
                let color = (1...4).first { token.range(at: $0).location != NSNotFound }!
                output += snippet.substring(with: NSRange(location: index, length: token.range.location - index))
                output += "<span class=\"tok\(color)\">\(snippet.substring(with: token.range))</span>"
                index = NSMaxRange(token.range)
            }
            output += snippet.substring(from: index)
            cursor = NSMaxRange(range)
            if remaining == 0 { stop.pointee = true }
        }
        return output + source.substring(from: cursor)
    }
}
