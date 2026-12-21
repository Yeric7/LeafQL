import Foundation

@main struct Export {
    static func main() {
        guard CommandLine.arguments.count == 2 else {
            FileHandle.standardError.write(Data("Usage: leafql-html FILE.md\n".utf8))
            exit(64)
        }
        let url = URL(fileURLWithPath: CommandLine.arguments[1])
        guard FileManager.default.isReadableFile(atPath: url.path) else {
            FileHandle.standardError.write(Data("Cannot read input file\n".utf8))
            exit(66)
        }
        print(Preview.read(url))
    }
}
