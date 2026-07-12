import Foundation
import UniformTypeIdentifiers

final class ShelfDropIngestion {
    func ingest(
        providers: [NSItemProvider],
        completion: @escaping (ShelfDropCandidate?) -> Void
    ) {
        for provider in providers {
            loadCandidate(from: provider, completion: completion)
        }
    }

    private func loadCandidate(
        from provider: NSItemProvider,
        completion: @escaping (ShelfDropCandidate?) -> Void
    ) {
        if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                completion(url.map(ShelfDropCandidate.file))
            }
            return
        }

        if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                completion(url.map(ShelfDropCandidate.link))
            }
            return
        }

        if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
            provider.loadDataRepresentation(forTypeIdentifier: UTType.plainText.identifier) { data, _ in
                let text = data.flatMap { String(data: $0, encoding: .utf8) }
                completion(text.map(ShelfDropCandidate.text))
            }
            return
        }

        completion(nil)
    }
}
