import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.regular)
app.activate(ignoringOtherApps: true)
let alert = NSAlert()
alert.messageText = "LeafQL"
alert.informativeText = """
Select a Markdown file in Finder and press Space.

If another viewer appears, check Quick Look under System Settings → General → Login Items & Extensions. Only one Markdown viewer may be used at a time.
"""
alert.addButton(withTitle: "Show Sample")
alert.addButton(withTitle: "Close")
if alert.runModal() == .alertFirstButtonReturn,
   let sample = Bundle.main.url(forResource: "Reading", withExtension: "md") {
    NSWorkspace.shared.activateFileViewerSelecting([sample])
}
