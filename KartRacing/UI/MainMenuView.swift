import SwiftUI

struct MainMenuView: View {
    @ObservedObject var gameState: GameState

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 30) {
                Text("🏎️ Kart Racing")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(.white)

                Text("2D Top-Down")
                    .font(.title3)
                    .foregroundColor(.gray)

                Spacer().frame(height: 40)

                Button {
                    gameState.startGame(mode: .race)
                } label: {
                    MenuButton(title: "🏁 竞速模式", subtitle: "纯速度对决")
                }

                Button {
                    gameState.startGame(mode: .item)
                } label: {
                    MenuButton(title: "🎯 道具模式", subtitle: "道具乱斗")
                }

                Button {
                    gameState.phase = .editor
                } label: {
                    MenuButton(title: "🗺️ 赛道编辑", subtitle: "创建自定义赛道")
                }
            }
            .padding()
        }
    }
}

struct MenuButton: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.title2.bold())
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.gray)
        }
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
