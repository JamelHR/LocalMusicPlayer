import SwiftUI

@main
struct LocalMusicPlayerApp: App {
    @StateObject private var library = MusicLibrary()
    @StateObject private var player = PlayerEngine.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(library)
                .environmentObject(player)
                .onAppear {
                    library.scan()
                }
        }
    }
}
