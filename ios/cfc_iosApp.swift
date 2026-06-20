import SwiftUI

@main
struct CFCiOSApp: App {
    @StateObject private var decoder = CimbarDecoder()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(decoder)
                .preferredColorScheme(.dark)
        }
    }
}
