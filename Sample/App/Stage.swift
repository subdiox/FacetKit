import FacetKit
import SwiftUI

struct Stage: View {
    let player: FacetAnimator
    let paused: Bool
    let rate: Int

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Circle().fill(.white.opacity(0.42))
                    .frame(width: min(proxy.size.width, proxy.size.height) * 0.86)
                FacetView(model: player.model, frameRate: paused ? 5 : rate) { _, delta in
                    if !paused { player.advance(by: delta) }
                }
                .accessibilityLabel("Character preview")
                .accessibilityHint("Drag to direct the character’s gaze")
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0).onChanged { event in
                    let x = event.location.x / max(1, proxy.size.width)
                    let y = event.location.y / max(1, proxy.size.height)
                    player.gaze = CGPoint(x: 2 * x - 1, y: 1 - 2 * y)
                }.onEnded { _ in player.gaze = .zero })
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .background(LinearGradient(colors: [Color(red: 0.82, green: 0.84, blue: 1),
            Color(red: 1, green: 0.91, blue: 0.88)], startPoint: .topLeading, endPoint: .bottomTrailing))
        .overlay(alignment: .topLeading) {
            Label("FacetKit", systemImage: "diamond.inset.filled")
                .font(.headline).foregroundStyle(.indigo)
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(.white.opacity(0.9), in: .capsule).padding()
        }
    }
}
