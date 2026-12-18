import FacetKit
import SwiftUI

struct Controls: View {
    let player: FacetAnimator
    let name: String
    @Binding var paused: Bool
    @Binding var rate: Int
    @Binding var zoom: Double
    @State private var selection = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var clips: [(group: String, index: Int)] {
        let groups = player.motions.keys.sorted()
        return (groups.filter { $0 == "Idle" } + groups.filter { $0 != "Idle" }).flatMap { group in
            (player.motions[group] ?? []).indices.map { (group, $0) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(name).font(.title.bold()).lineLimit(1).minimumScaleFactor(0.65)
                    Spacer()
                    Button(paused ? "Play" : "Pause", systemImage: paused ? "play.fill" : "pause.fill") {
                        paused.toggle()
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .accessibilityIdentifier("playback")
                }
                if !clips.isEmpty {
                    HStack {
                        Button("Previous motion", systemImage: "backward.end.fill") { select(-1) }
                        Spacer()
                        Menu {
                            ForEach(clips.indices, id: \.self) { i in
                                Button(title(i)) { start(i) }
                            }
                        } label: {
                            Text(title(selection)).font(.headline)
                        }
                        .labelStyle(.titleAndIcon)
                        Spacer()
                        Button("Next motion", systemImage: "forward.end.fill") { select(1) }
                            .accessibilityIdentifier("next")
                    }
                    .labelStyle(.iconOnly).buttonStyle(.bordered).controlSize(.large)
                }
                HStack {
                    Text("Zoom")
                    Slider(value: $zoom, in: 1...3) { Text("Zoom") }.labelsHidden()
                    Text(zoom, format: .number.precision(.fractionLength(1)))
                        .monospacedDigit().foregroundStyle(.secondary)
                }
                HStack {
                    Text("Target FPS")
                    Picker("Target FPS", selection: $rate) {
                        ForEach([30, 60, 120], id: \.self) { Text("\($0)").tag($0) }
                    }
                    .pickerStyle(.segmented).labelsHidden().disabled(reduceMotion)
                }
                Label("Drag on the preview to guide the eyes.", systemImage: "hand.draw")
                    .font(.callout).foregroundStyle(.secondary)
            }
            .padding(22)
        }
        .bounceWhenNeeded()
        .onAppear {
            if !clips.isEmpty && !player.isPlaying { start(selection) }
        }
    }

    private func title(_ index: Int) -> String {
        let clip = clips[index]
        return "\(clip.group) \(clip.index + 1)"
    }

    private func select(_ step: Int) {
        start((selection + step + clips.count) % clips.count)
        paused = false
    }

    private func start(_ index: Int) {
        let clip = clips[index]
        if player.play(clip.group, index: clip.index, loop: true, force: true) {
            selection = index
            player.advance(by: 0)
        }
    }
}

private extension View {
    @ViewBuilder func bounceWhenNeeded() -> some View {
        if #available(iOS 16.4, *) {
            scrollBounceBehavior(.basedOnSize)
        } else {
            self
        }
    }
}
