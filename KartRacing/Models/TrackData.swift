import Foundation

enum TileType: Int, Codable {
    case grass = 0
    case road = 1
    case wall = 2
    case start = 3
    case itemBox = 4
}

struct TrackData: Codable {
    let width: Int
    let height: Int
    let tileSize: Int
    let tiles: [[Int]]  // row-major: tiles[row][col]
    let startPosition: [Int]  // [col, row]
    let startAngle: Double
    let checkpoints: [[Int]]  // [[col, row], ...]
    let waypoints: [[Double]]  // [[x, y], ...] for AI

    func tileAt(col: Int, row: Int) -> TileType {
        guard row >= 0, row < height, col >= 0, col < width else { return .wall }
        return TileType(rawValue: tiles[row][col]) ?? .grass
    }
}
