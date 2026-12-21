import Foundation

@main struct Tests {
    static func main() throws {
        let reading = Preview.read(URL(fileURLWithPath: "Fixtures/Reading.md"))
        for item in ["<h1 id=\"tour-du-lac\">Tour du lac</h1>", "<table>", "checkbox", "<del>", "湖畔", "Map of the trail"] {
            precondition(reading.contains(item), item)
        }
        precondition(reading.contains("<aside>title: Evening walk</aside>"))
        precondition(!reading.contains("<h2>title:"))
        let header = Preview.render(Data("---\r\ntitle: <img>\r\n---\r\n# Test".utf8))
        precondition(header.contains("<aside>title: &lt;img&gt;</aside><h1 id=\"test\">Test</h1>"))
        let guide = Preview.read(URL(fileURLWithPath: "Fixtures/Guide.markdown"))
        precondition(guide.contains("alert tip") && guide.contains("alert note"))
        precondition(guide.contains(">sh</span>"))
        let literal = Preview.render(Data("```\n> [!TIP]\n```".utf8))
        precondition(literal.contains("[!TIP]"))
        precondition(reading.contains(#"<a href="https://example.org/route" title="https://example.org/route">route</a>"#))
        let links = Preview.render(Data("[**Guide**](./file.md) <https://example.org> [](docs) [unsafe](<x&y>)".utf8))
        precondition(links.contains(#"<span class="link"><strong>Guide</strong></span>"#))
        precondition(links.components(separatedBy: "https://example.org").count == 4)
        precondition(links.contains(#"<span class="link">docs</span>"#))
        precondition(links.contains("x&amp;y") && !links.contains("href=\"docs"))
        let room = Preview.read(URL(fileURLWithPath: "Fixtures/Links.md"))
        for token in ["href=\"#notes\"", "id=\"notes\"", "footnote-backref", "On this page", "tok4\">let", "tok2\">&quot;"] {
            precondition(room.contains(token), token)
        }
        let repeatTitle = Preview.render(Data("## Café\n## Café\n## Café-1".utf8))
        precondition(repeatTitle.contains("id=\"café-1\"") && repeatTitle.contains("id=\"café-1-1\""))
        let safety = Preview.read(URL(fileURLWithPath: "Fixtures/Safety.md"))
        precondition(safety.contains("last paragraph") && safety.contains("&lt;script&gt;"))
        for item in ["<script", "<img", "href=\"file:", "href=\"sample-app:", "<iframe", "private.png", "href=\"javascript:", "href=\"data:", "href=\"//"] {
            precondition(!safety.contains(item), item)
        }
        precondition(safety.contains(#"href="https://example.invalid/pixel.png""#))
        let nested = Preview.render(Data("[![logo](https://images.example.org/)](https://example.org/)".utf8))
        precondition(nested.contains("href=\"https://example.org/\"") && !nested.contains("images.example.org"))
        let code = Preview.render(Data("```js\nconst x = '<img src=x>';\n```".utf8))
        precondition(code.contains("&lt;img src=x&gt;") && !code.contains("<img"))
        precondition(Preview.render(Data()).contains("Empty Markdown"))
        precondition(Preview.render(Data([255])).contains("Expected"))
        precondition(Preview.render(Data(repeating: 65, count: Preview.limit + 1)).contains("Limited preview"))
        precondition(Preview.render(Data("\u{feff}# Hello\r\n".utf8)).contains("<h1 id=\"hello\">Hello</h1>"))
        try reading.write(toFile: ".build/Reading.html", atomically: true, encoding: .utf8)
        print("Rendering, safety and input checks passed")
    }
}
