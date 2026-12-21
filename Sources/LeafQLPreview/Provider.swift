import QuickLookUI
import UniformTypeIdentifiers

@objc(LeafQLProvider)
final class LeafQLProvider: QLPreviewProvider, QLPreviewingController {
    func providePreview(for request: QLFilePreviewRequest,
                        completionHandler: @escaping (QLPreviewReply?, Error?) -> Void) {
        let url = request.fileURL
        let reply = QLPreviewReply(dataOfContentType: .html,
                                   contentSize: CGSize(width: 800, height: 900)) { reply in
            reply.stringEncoding = .utf8
            return Data(Preview.read(url).utf8)
        }
        completionHandler(reply, nil)
    }
}
