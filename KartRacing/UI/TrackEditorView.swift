import SwiftUI

struct TrackEditorView: View {
    @ObservedObject var gameState: GameState
    @State private var tiles: [[Int]] = Array(repeating: Array(repeating: 0, count: 30), count: 40)
    @State private var selectedTile: TileType = .road
    @State private var showExportAlert = false
    @State private var exportedJSON = ""

    let gridWidth = 30
    let gridHeight = 40
    let cellSize: CGFloat = 12

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                Button("← 返回") { gameState.returnToMenu() }
                    .foregroundColor(.white)
                Spacer()
                Button("导出JSON") { exportTrack() }
                    .foregroundColor(.cyan)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            // Tile selector
            HStack(spacing: 8) {
                ForEach([TileType.grass, .road, .wall, .start, .itemBox], id: \.rawValue) { type in
                    Button {
                        selectedTile = type
                    } label: {
                        VStack(spacing: 2) {
                            Rectangle()
                                .fill(editorColor(for: type))
                                .frame(width: 28, height: 28)
                                .border(selectedTile == type ? Color.white : Color.clear, width: 2)
                            Text(tileName(type))
                                .font(.system(size: 9))
                                .foregroundColor(.white)
                        }
                    }
                }
            }
            .padding(.vertical, 8)

            // Grid
            ScrollView([.horizontal, .vertical]) {
                let totalWidth = CGFloat(gridWidth) * cellSize
                let totalHeight = CGFloat(gridHeight) * cellSize

                Canvas { context, size in
                    for row in 0..<gridHeight {
                        for col in 0..<gridWidth {
                            let tileType = TileType(rawValue: tiles[row][col]) ?? .grass
                            let rect = CGRect(x: CGFloat(col) * cellSize, y: CGFloat(row) * cellSize, width: cellSize, height: cellSize)
                            context.fill(Path(rect), with: .color(editorColor(for: tileType)))
                            context.stroke(Path(rect), with: .color(.black.opacity(0.3)), lineWidth: 0.5)
                        }
                    }
                }
                .frame(width: totalWidth, height: totalHeight)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let col = Int(value.location.x / cellSize)
                            let row = Int(value.location.y / cellSize)
                            if row >= 0, row < gridHeight, col >= 0, col < gridWidth {
                                tiles[row][col] = selectedTile.rawValue
                            }
                        }
                )
            }

            Spacer()
        }
        .background(Color.black)
        .alert("JSON导出成功", isPresented: $showExportAlert) {
            Button("OK") {}
        } message: {
            Text("已保存到Documents/custom_track.json")
        }
    }

    private func exportTrack() {
        // Build track data
        var startPos = [15, 20]
        for row in 0..<gridHeight {
            for col in 0..<gridWidth {
                if tiles[row][col] == TileType.start.rawValue {
                    startPos = [col, row]
                }
            }
        }

        let track: [String: Any] = [
            "width": gridWidth,
            "height": gridHeight,
            "tileSize": 64,
            "tiles": tiles,
            "startPosition": startPos,
            "startAngle": 90.0,
            "checkpoints": [[startPos[0], max(0, startPos[1] - 10)],
                           [max(0, startPos[0] - 8), startPos[1]],
                           [startPos[0], min(gridHeight - 1, startPos[1] + 10)],
                           [min(gridWidth - 1, startPos[0] + 8), startPos[1]]],
            "waypoints": generateWaypoints(start: startPos)
        ]

        if let data = try? JSONSerialization.data(withJSONObject: track, options: .prettyPrinted) {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let url = docs.appendingPathComponent("custom_track.json")
            try? data.write(to: url)
            showExportAlert = true
        }
    }

    private func generateWaypoints(start: [Int]) -> [[Double]] {
        // Simple: generate waypoints from road tiles in a rough path
        var points: [[Double]] = []
        let cx = Double(start[0]) * 64
        let cy = Double(start[1]) * 64
        for i in 0..<16 {
            let angle = Double(i) / 16.0 * 2 * .pi
            points.append([cx + cos(angle) * 300, cy + sin(angle) * 400])
        }
        return points
    }

    private func editorColor(for tile: TileType) -> Color {
        switch tile {
        case .grass: return Color(red: 0.2, green: 0.5, blue: 0.2)
        case .road: return Color(white: 0.4)
        case .wall: return Color(red: 0.6, green: 0.3, blue: 0.2)
        case .start: return Color(white: 0.6)
        case .itemBox: return Color(red: 0.8, green: 0.8, blue: 0.2)
        }
    }

    private func tileName(_ type: TileType) -> String {
        switch type {
        case .grass: return "草地"
        case .road: return "道路"
        case .wall: return "墙壁"
        case .start: return "起点"
        case .itemBox: return "道具"
        }
    }
}
