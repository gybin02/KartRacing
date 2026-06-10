import SpriteKit

enum BoostLevel: Int {
    case none = 0, blue = 1, yellow = 2, red = 3

    var boostForce: CGFloat {
        switch self {
        case .none: return 0
        case .blue: return 400
        case .yellow: return 700
        case .red: return 1000
        }
    }

    var color: UIColor {
        switch self {
        case .none: return .clear
        case .blue: return .cyan
        case .yellow: return .yellow
        case .red: return .red
        }
    }
}

class Kart: SKSpriteNode {
    let maxSpeed: CGFloat = 300
    let acceleration: CGFloat = 600
    let steeringSpeed: CGFloat = 4.0
    let linearDrag: CGFloat = 0.96
    var velocity: CGVector = .zero
    var isPlayer: Bool = true
    var speedMultiplier: CGFloat = 1.0

    // Drift state
    var isDrifting: Bool = false
    var driftTime: TimeInterval = 0
    var boostLevel: BoostLevel = .none
    private var driftParticleLeft: SKShapeNode?
    private var driftParticleRight: SKShapeNode?

    init(color: UIColor = .cyan, isPlayer: Bool = true) {
        self.isPlayer = isPlayer
        let size = CGSize(width: 20, height: 36)
        let texture = Kart.makeTexture(size: size, color: color)
        super.init(texture: texture, color: color, size: size)
        setupPhysics()
        setupDriftParticles()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setupPhysics() {
        physicsBody = SKPhysicsBody(rectangleOf: size)
        physicsBody?.mass = 1.0
        physicsBody?.friction = 0.3
        physicsBody?.restitution = 0.2
        physicsBody?.linearDamping = 0
        physicsBody?.angularDamping = 0
        physicsBody?.allowsRotation = false
        physicsBody?.categoryBitMask = 0x1
        physicsBody?.collisionBitMask = 0x2
        physicsBody?.contactTestBitMask = 0x4
    }

    private func setupDriftParticles() {
        let make = { () -> SKShapeNode in
            let node = SKShapeNode(circleOfRadius: 3)
            node.fillColor = .orange
            node.strokeColor = .clear
            node.alpha = 0
            return node
        }
        driftParticleLeft = make()
        driftParticleRight = make()
        driftParticleLeft!.position = CGPoint(x: -8, y: -16)
        driftParticleRight!.position = CGPoint(x: 8, y: -16)
        addChild(driftParticleLeft!)
        addChild(driftParticleRight!)
    }

    func update(dt: TimeInterval, steer: CGFloat, throttle: Bool, driftInput: Bool) {
        let speed = hypot(velocity.dx, velocity.dy)

        // Drift logic
        let canDrift = driftInput && abs(steer) > 0 && speed > 50
        if canDrift && !isDrifting {
            startDrift()
        } else if !canDrift && isDrifting {
            endDrift()
        }

        if isDrifting {
            driftTime += dt
            updateBoostLevel()
        }

        // Steering
        var effectiveSteer = steer
        if isDrifting {
            effectiveSteer *= 1.4 // sharper turning while drifting
        }
        if speed > 10 {
            zRotation += effectiveSteer * steeringSpeed * CGFloat(dt)
        }

        // Acceleration
        if throttle {
            let dir = CGVector(dx: -sin(zRotation), dy: cos(zRotation))
            velocity.dx += dir.dx * acceleration * CGFloat(dt)
            velocity.dy += dir.dy * acceleration * CGFloat(dt)
        }

        // Clamp speed
        let effectiveMax = maxSpeed * speedMultiplier
        let currentSpeed = hypot(velocity.dx, velocity.dy)
        if currentSpeed > effectiveMax {
            let scale = effectiveMax / currentSpeed
            velocity.dx *= scale
            velocity.dy *= scale
        }

        // Lateral friction - less when drifting
        let forward = CGVector(dx: -sin(zRotation), dy: cos(zRotation))
        let right = CGVector(dx: cos(zRotation), dy: sin(zRotation))
        let forwardSpeed = velocity.dx * forward.dx + velocity.dy * forward.dy
        let lateralSpeed = velocity.dx * right.dx + velocity.dy * right.dy
        let lateralGrip: CGFloat = isDrifting ? 0.75 : 0.9
        velocity.dx = forward.dx * forwardSpeed + right.dx * lateralSpeed * lateralGrip
        velocity.dy = forward.dy * forwardSpeed + right.dy * lateralSpeed * lateralGrip

        // Drag
        velocity.dx *= linearDrag
        velocity.dy *= linearDrag

        // Apply velocity
        position.x += velocity.dx * CGFloat(dt)
        position.y += velocity.dy * CGFloat(dt)
        physicsBody?.velocity = .zero
    }

    private func startDrift() {
        isDrifting = true
        driftTime = 0
        boostLevel = .none
        driftParticleLeft?.alpha = 1
        driftParticleRight?.alpha = 1
    }

    private func endDrift() {
        isDrifting = false
        driftParticleLeft?.alpha = 0
        driftParticleRight?.alpha = 0

        // Apply boost
        if boostLevel != .none {
            let dir = CGVector(dx: -sin(zRotation), dy: cos(zRotation))
            velocity.dx += dir.dx * boostLevel.boostForce
            velocity.dy += dir.dy * boostLevel.boostForce
        }
        driftTime = 0
        boostLevel = .none
    }

    private func updateBoostLevel() {
        let prev = boostLevel
        if driftTime > 2.0 {
            boostLevel = .red
        } else if driftTime > 1.2 {
            boostLevel = .yellow
        } else if driftTime > 0.5 {
            boostLevel = .blue
        }
        if boostLevel != prev {
            driftParticleLeft?.fillColor = boostLevel.color
            driftParticleRight?.fillColor = boostLevel.color
        }
    }

    private static func makeTexture(size: CGSize, color: UIColor) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            color.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            UIColor.white.setFill()
            let path = UIBezierPath()
            path.move(to: CGPoint(x: size.width / 2, y: 0))
            path.addLine(to: CGPoint(x: size.width * 0.3, y: size.height * 0.25))
            path.addLine(to: CGPoint(x: size.width * 0.7, y: size.height * 0.25))
            path.close()
            path.fill()
        }
        return SKTexture(image: image)
    }
}
