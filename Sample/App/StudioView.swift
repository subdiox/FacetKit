import FacetKit
import SwiftUI

struct StudioView: View {
    @State private var player: FacetAnimator?
    @State private var name = ""
    @State private var failure: String?

    var body: some View {
        Group {
            if let player {
                Studio(player: player, name: name)
            } else if let failure {
                VStack {
                    Label("Model unavailable", systemImage: "cube.transparent").font(.headline)
                    Text(failure).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                .padding()
            } else {
                ProgressView("Loading model")
            }
        }
        .task { await load() }
    }

    private func load() async {
        guard let folder = Bundle.main.resourceURL?.appending(path: "Models"),
              let file = try? String(contentsOf: folder.appending(path: "manifest.txt"), encoding: .utf8)
        else {
            failure = "Run Scripts/sample.sh with a model3.json file and rebuild the sample."
            return
        }
        do {
            let url = folder.appending(path: "Character").appending(path: file)
            let loaded = try await FacetAnimator.load(from: url)
            try Task.checkCancellation()
            name = String(file.dropLast(".model3.json".count))
            player = loaded
        } catch is CancellationError {
            return
        } catch {
            failure = error.localizedDescription
        }
    }
}
