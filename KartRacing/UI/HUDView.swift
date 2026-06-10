import SwiftUI

struct HUDView: View {
    @ObservedObject var gameState: GameState

    var body: some View {
        VStack {
            // Item display
            HStack {
                Spacer()
                if !gameState.currentItem.isEmpty {
                    Text(gameState.currentItem)
                        .font(.system(size: 32))
                        .padding(8)
                        .background(Color.black.opacity(0.5))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(.top, 60)
            .padding(.trailing, 16)

            Spacer()

            HStack(spacing: 16) {
                // Left turn
                ControlButton(label: "◀︎") { pressing in
                    gameState.steerInput = pressing ? -1 : (gameState.steerInput == -1 ? 0 : gameState.steerInput)
                }
                // Accelerate
                ControlButton(label: "▲") { pressing in
                    gameState.isAccelerating = pressing
                }
                // Right turn
                ControlButton(label: "▶︎") { pressing in
                    gameState.steerInput = pressing ? 1 : (gameState.steerInput == 1 ? 0 : gameState.steerInput)
                }
                // Drift
                ControlButton(label: "D") { pressing in
                    gameState.isDrifting = pressing
                }
                // Use item
                ControlButton(label: "🎯") { pressing in
                    if pressing { gameState.useItem = true }
                }
            }
            .padding(.bottom, 40)
        }
    }
}

struct ControlButton: View {
    let label: String
    let onChange: (Bool) -> Void

    @State private var isPressed = false

    var body: some View {
        Text(label)
            .font(.system(size: 24, weight: .bold))
            .frame(width: 60, height: 60)
            .background(isPressed ? Color.white.opacity(0.4) : Color.white.opacity(0.2))
            .clipShape(Circle())
            .foregroundColor(.white)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressed {
                            isPressed = true
                            onChange(true)
                        }
                    }
                    .onEnded { _ in
                        isPressed = false
                        onChange(false)
                    }
            )
    }
}
