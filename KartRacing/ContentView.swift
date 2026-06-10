import SwiftUI
import SpriteKit

struct ContentView: View {
    @StateObject private var gameState = GameState()

    var body: some View {
        ZStack {
            switch gameState.phase {
            case .menu:
                MainMenuView(gameState: gameState)
            case .countdown, .racing:
                if let scene = gameState.scene {
                    SpriteView(scene: scene)
                        .ignoresSafeArea()
                    HUDView(gameState: gameState)
                }
            case .finished:
                ResultView(gameState: gameState)
            case .editor:
                TrackEditorView(gameState: gameState)
            }
        }
    }
}
