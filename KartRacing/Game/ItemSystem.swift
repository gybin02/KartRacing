import SpriteKit

enum ItemType: CaseIterable {
    case missile, banana, boost

    var name: String {
        switch self {
        case .missile: return "🚀"
        case .banana: return "🍌"
        case .boost: return "⚡"
        }
    }
}

class ItemBox: SKSpriteNode {
    var isActive = true
    private let respawnTime: TimeInterval = 5.0

    init() {
        let size = CGSize(width: 28, height: 28)
        super.init(texture: nil, color: .yellow, size: size)
        name = "itemBox"
        setupPhysics()
        addQuestionMark()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setupPhysics() {
        physicsBody = SKPhysicsBody(rectangleOf: size)
        physicsBody?.isDynamic = false
        physicsBody?.categoryBitMask = 0x8
        physicsBody?.collisionBitMask = 0
        physicsBody?.contactTestBitMask = 0x1
    }

    private func addQuestionMark() {
        let label = SKLabelNode(text: "?")
        label.fontSize = 18
        label.fontName = "Helvetica-Bold"
        label.verticalAlignmentMode = .center
        label.fontColor = .black
        addChild(label)
    }

    func collect() {
        guard isActive else { return }
        isActive = false
        alpha = 0.2

        let wait = SKAction.wait(forDuration: respawnTime)
        let restore = SKAction.run { [weak self] in
            self?.isActive = true
            self?.alpha = 1.0
        }
        run(.sequence([wait, restore]))
    }
}

class Missile: SKSpriteNode {
    let missileSpeed: CGFloat = 500
    let ownerIsPlayer: Bool

    init(position: CGPoint, angle: CGFloat, ownerIsPlayer: Bool) {
        self.ownerIsPlayer = ownerIsPlayer
        super.init(texture: nil, color: .red, size: CGSize(width: 8, height: 16))
        self.position = position
        self.zRotation = angle
        name = "missile"

        physicsBody = SKPhysicsBody(rectangleOf: size)
        physicsBody?.isDynamic = true
        physicsBody?.categoryBitMask = 0x10
        physicsBody?.collisionBitMask = 0x2
        physicsBody?.contactTestBitMask = 0x1
        physicsBody?.velocity = CGVector(dx: -sin(angle) * missileSpeed, dy: cos(angle) * missileSpeed)
        physicsBody?.linearDamping = 0

        // Auto-remove after 3 seconds
        run(.sequence([.wait(forDuration: 3), .removeFromParent()]))
    }

    required init?(coder: NSCoder) { fatalError() }
}

class Banana: SKSpriteNode {
    init(position: CGPoint) {
        super.init(texture: nil, color: .init(red: 1, green: 0.9, blue: 0, alpha: 1), size: CGSize(width: 14, height: 14))
        self.position = position
        name = "banana"

        physicsBody = SKPhysicsBody(circleOfRadius: 7)
        physicsBody?.isDynamic = false
        physicsBody?.categoryBitMask = 0x20
        physicsBody?.collisionBitMask = 0
        physicsBody?.contactTestBitMask = 0x1

        let label = SKLabelNode(text: "🍌")
        label.fontSize = 12
        label.verticalAlignmentMode = .center
        addChild(label)
    }

    required init?(coder: NSCoder) { fatalError() }
}
