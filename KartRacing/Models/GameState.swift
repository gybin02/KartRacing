import SwiftUI
import SpriteKit

enum GamePhase {
    case menu, countdown, racing, finished, editor
}

enum GameMode {
    case race, item
}

class GameState: ObservableObject {
    @Published var phase: GamePhase = .menu
    @Published var mode: GameMode = .race
    @Published var currentLap: Int = 0
    @Published var totalLaps: Int = 3
    @Published var raceTime: TimeInterval = 0
    @Published var currentItem: String = ""

    // Input
    @Published var steerInput: CGFloat = 0
    @Published var isAccelerating: Bool = false
    @Published var isDrifting: Bool = false
    @Published var useItem: Bool = false

    var scene: GameScene?

    func startGame(mode: GameMode) {
        self.mode = mode
        self.currentLap = 0
        self.raceTime = 0
        self.currentItem = ""

        let scene = GameScene(size: UIScreen.main.bounds.size)
        scene.scaleMode = .resizeFill
        scene.gameState = self
        scene.itemsEnabled = (mode == .item)
        self.scene = scene
        phase = .countdown
    }

    func returnToMenu() {
        phase = .menu
        scene = nil
        steerInput = 0
        isAccelerating = false
        isDrifting = false
    }
}
