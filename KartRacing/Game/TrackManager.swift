import SpriteKit

class TrackManager {
    let trackData: TrackData
    let tileSize: CGFloat
    private var wallNodes: [SKNode] = []

    init(trackData: TrackData) {
        self.trackData = trackData
        self.tileSize = CGFloat(trackData.tileSize)
    }

    static func load(named name: String) -> TrackManager? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let track = try? JSONDecoder().decode(TrackData.self, from: data) else { return nil }
        return TrackManager(trackData: track)
    }

    func buildTrack(in scene: SKScene) {
        for row in 0..<trackData.height {
            for col in 0..<trackData.width {
                let tileType = trackData.tileAt(col: col, row: row)
                let pos = tilePosition(col: col, row: row)
                let node = SKSpriteNode(color: color(for: tileType), size: CGSize(width: tileSize, height: tileSize))
                node.position = pos
                node.zPosition = -1
                scene.addChild(node)

                if tileType == .wall {
                    node.physicsBody = SKPhysicsBody(rectangleOf: node.size)
                    node.physicsBody?.isDynamic = false
                    node.physicsBody?.categoryBitMask = 0x2
                    node.physicsBody?.friction = 0.8
                    wallNodes.append(node)
                }
            }
        }
    }

    func tilePosition(col: Int, row: Int) -> CGPoint {
        CGPoint(x: CGFloat(col) * tileSize + tileSize / 2,
                y: CGFloat(trackData.height - 1 - row) * tileSize + tileSize / 2)
    }

    func startPosition() -> CGPoint {
        let col = trackData.startPosition[0]
        let row = trackData.startPosition[1]
        return tilePosition(col: col, row: row)
    }

    func tileTypeAt(position: CGPoint) -> TileType {
        let col = Int(position.x / tileSize)
        let row = trackData.height - 1 - Int(position.y / tileSize)
        return trackData.tileAt(col: col, row: row)
    }

    private func color(for tile: TileType) -> UIColor {
        switch tile {
        case .grass: return UIColor(red: 0.2, green: 0.5, blue: 0.2, alpha: 1)
        case .road: return UIColor(white: 0.4, alpha: 1)
        case .wall: return UIColor(red: 0.6, green: 0.3, blue: 0.2, alpha: 1)
        case .start: return UIColor(white: 0.5, alpha: 1)
        case .itemBox: return UIColor(red: 0.8, green: 0.8, blue: 0.2, alpha: 1)
        }
    }
}
