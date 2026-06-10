import SwiftUI

struct ResultView: View {
    @ObservedObject var gameState: GameState

    var body: some View {
        ZStack {
            Color.black.opacity(0.9).ignoresSafeArea()

            VStack(spacing: 24) {
                Text("🏁 完赛!")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(.white)

                Text(formatTime(gameState.raceTime))
                    .font(.system(size: 48, weight: .bold, design: .monospaced))
                    .foregroundColor(.cyan)

                Text("\(gameState.totalLaps) 圈完成")
                    .font(.title3)
                    .foregroundColor(.gray)

                Spacer().frame(height: 40)

                Button {
                    gameState.startGame(mode: gameState.mode)
                } label: {
                    Text("🔄 再来一局")
                        .font(.title3.bold())
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue.opacity(0.6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Button {
                    gameState.returnToMenu()
                } label: {
                    Text("🏠 返回菜单")
                        .font(.title3.bold())
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.white.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(32)
        }
    }

    private func formatTime(_ t: TimeInterval) -> String {
        let mins = Int(t) / 60
        let secs = Int(t) % 60
        let ms = Int((t - Double(Int(t))) * 100)
        return String(format: "%d:%02d.%02d", mins, secs, ms)
    }
}
