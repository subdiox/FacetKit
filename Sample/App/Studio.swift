import FacetKit
import SwiftUI

struct Studio: View {
    let player: FacetAnimator
    let name: String
    @State private var paused = false
    @State private var rate = 60
    @State private var zoom = 1.5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width >= 700 || proxy.size.width > proxy.size.height * 1.2
            let layout = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            layout {
                Stage(player: player, paused: paused, rate: rate)
                Controls(player: player, name: name, paused: $paused, rate: $rate, zoom: $zoom)
                    .frame(width: wide ? min(340, proxy.size.width * 0.46) : nil,
                           height: wide ? nil : min(310, proxy.size.height * 0.46))
                    .background(.regularMaterial)
            }
        }
        .onChange(of: zoom, initial: true) {
            player.model.zoom = Float(zoom)
            player.model.offset = CGPoint(x: 0, y: 1 - zoom)
        }
        .onChange(of: reduceMotion, initial: true) {
            if reduceMotion { rate = 30; paused = true }
        }
    }
}
