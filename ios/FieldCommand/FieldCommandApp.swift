import SwiftUI
import AVFoundation

@main
struct FieldCommandApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var game = GameController()

    init() {
        // Ambient: game sounds mix with your music and respect the silent switch.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    var body: some Scene {
        WindowGroup {
            GameView(controller: game)
                .ignoresSafeArea()
                .background(Color(red: 0x10 / 255, green: 0x14 / 255, blue: 0x18 / 255))
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .all)
                .preferredColorScheme(.dark)
        }
        .onChange(of: scenePhase) { phase in
            // Leaving the app pauses the match and writes a save.
            if phase != .active { game.pauseAndSave() }
        }
    }
}
