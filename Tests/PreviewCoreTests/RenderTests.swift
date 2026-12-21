import Foundation

@main struct Tests {
    static func main() throws {
        let reading = Preview.read(URL(fileURLWithPath: "Fixtures/Reading.md"))
        for item in ["<h1>Tour du lac</h1>", "<table>", "checkbox", "<del>", "湖畔", "Map of the trail"] {
            precondition(reading.contains(item), item)
        }
        let safety = Preview.read(URL(fileURLWithPath: "Fixtures/Safety.md"))
        precondition(safety.contains("last paragraph") && safety.contains("&lt;script&gt;"))
        for item in ["<script", "<img", "href=", "<iframe", "private.png", "pixel.png"] {
            precondition(!safety.contains(item), item)
        }
        precondition(Preview.render(Data()).contains("Empty Markdown"))
        precondition(Preview.render(Data([255])).contains("Expected"))
        precondition(Preview.render(Data(repeating: 65, count: Preview.limit + 1)).contains("Limited preview"))
        precondition(Preview.render(Data("\u{feff}# Hello\r\n".utf8)).contains("<h1>Hello</h1>"))
        try reading.write(toFile: ".build/Reading.html", atomically: true, encoding: .utf8)
        print("Rendering, safety and input checks passed")
    }
}
