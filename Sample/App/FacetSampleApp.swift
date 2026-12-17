import SwiftUI

@main
struct FacetSampleApp: App {
    var body: some Scene {
        WindowGroup("FacetKit") {
            StudioView()
                .tint(.indigo)
                #if os(macOS)
                .frame(minWidth: 640, minHeight: 460)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 900, height: 640)
        #endif
    }
}
