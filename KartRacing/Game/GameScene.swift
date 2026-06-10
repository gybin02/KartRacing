import SpriteKit

class GameScene: SKScene, SKPhysicsContactDelegate {
    weak var gameState: GameState?
    let cameraNode = SKCameraNode()
    var playerKart: Kart!
    var trackManager: TrackManager?
    private var lastUpdate: TimeInterval = 0

    // AI
    var aiDrivers: [AIDriver] = []

    // Items
    var playerItem: ItemType? = nil
    var aiItems: [ItemType?] = []
    var itemsEnabled: Bool = true

    // Checkpoint system
    private var checkpointNodes: [SKNode] = []
    private var nextCheckpoint: Int = 0
    private var currentLap: Int = 0
    private var raceStartTime: TimeInterval = 0
    private var raceTime: TimeInterval = 0
    private var lapStartTime: TimeInterval = 0
    private var raceFinished = false
    let totalLaps = 3

    // HUD labels
    private var lapLabel: SKLabelNode!
    private var timeLabel: SKLabelNode!

    override func didMove(to view: SKView) {
        backgroundColor = .darkGray
        physicsWorld.gravity = .zero
        physicsWorld.contactDelegate = self

        addChild(cameraNode)
        camera = cameraNode

        if let tm = TrackManager.load(named: "track1") {
            trackManager = tm
            tm.buildTrack(in: self)
            setupCheckpoints(tm: tm)
            if itemsEnabled { placeItemBoxes(tm: tm) }
        }

        playerKart = Kart(color: .cyan, isPlayer: true)
        playerKart.position = trackManager?.startPosition() ?? .zero
        playerKart.zRotation = CGFloat((trackManager?.trackData.startAngle ?? 90) * .pi / 180)
        addChild(playerKart)

        setupAI()
        cameraNode.position = playerKart.position
        setupHUDLabels()
        startCountdown()
    }

    private var countdownActive = true

    private func startCountdown() {
        let label = SKLabelNode(fontNamed: "Helvetica-Bold")
        label.fontSize = 60
        label.fontColor = .white
        label.zPosition = 200
        label.position = .zero
        cameraNode.addChild(label)

        let seq = SKAction.sequence([
            SKAction.run { label.text = "3" },
            SKAction.wait(forDuration: 1),
            SKAction.run { label.text = "2" },
            SKAction.wait(forDuration: 1),
            SKAction.run { label.text = "1" },
            SKAction.wait(forDuration: 1),
            SKAction.run { [weak self] in
                label.text = "GO!"
                self?.countdownActive = false
                DispatchQueue.main.async { self?.gameState?.phase = .racing }
            },
            SKAction.wait(forDuration: 0.5),
            SKAction.run { label.removeFromParent() }
        ])
        label.run(seq)
    }

    private func setupAI() {
        guard let tm = trackManager else { return }
        let waypoints = tm.trackData.waypoints.map { CGPoint(x: $0[0], y: CGFloat(tm.trackData.height * tm.trackData.tileSize) - $0[1]) }
        let colors: [UIColor] = [.red, .orange]
        let difficulties: [CGFloat] = [0.85, 0.75]

        for i in 0..<2 {
            let aiKart = Kart(color: colors[i], isPlayer: false)
            let startPos = trackManager?.startPosition() ?? .zero
            aiKart.position = CGPoint(x: startPos.x + CGFloat((i + 1) * 40), y: startPos.y - 30)
            aiKart.zRotation = playerKart.zRotation
            addChild(aiKart)
            let driver = AIDriver(kart: aiKart, waypoints: waypoints, difficulty: difficulties[i])
            aiDrivers.append(driver)
            aiItems.append(nil)
        }
    }

    private func placeItemBoxes(tm: TrackManager) {
        // Place item boxes along the track at waypoint positions (every 4th)
        let wps = tm.trackData.waypoints
        for i in stride(from: 0, to: wps.count, by: 4) {
            let box = ItemBox()
            let y = CGFloat(tm.trackData.height * tm.trackData.tileSize) - wps[i][1]
            box.position = CGPoint(x: wps[i][0], y: y)
            box.zPosition = 1
            addChild(box)
        }
    }

    private func setupCheckpoints(tm: TrackManager) {
        let cpSize = CGSize(width: tm.tileSize * 3, height: tm.tileSize)
        for (i, cp) in tm.trackData.checkpoints.enumerated() {
            let node = SKNode()
            node.position = tm.tilePosition(col: cp[0], row: cp[1])
            node.name = "checkpoint_\(i)"
            let body = SKPhysicsBody(rectangleOf: cpSize)
            body.isDynamic = false
            body.categoryBitMask = 0x4
            body.collisionBitMask = 0
            body.contactTestBitMask = 0x1
            node.physicsBody = body
            addChild(node)
            checkpointNodes.append(node)
        }
    }

    private func setupHUDLabels() {
        lapLabel = SKLabelNode(fontNamed: "Helvetica-Bold")
        lapLabel.fontSize = 18
        lapLabel.fontColor = .white
        lapLabel.horizontalAlignmentMode = .left
        lapLabel.position = CGPoint(x: -size.width / 2 + 16, y: size.height / 2 - 50)
        lapLabel.zPosition = 100
        cameraNode.addChild(lapLabel)

        timeLabel = SKLabelNode(fontNamed: "Helvetica-Bold")
        timeLabel.fontSize = 18
        timeLabel.fontColor = .white
        timeLabel.horizontalAlignmentMode = .right
        timeLabel.position = CGPoint(x: size.width / 2 - 16, y: size.height / 2 - 50)
        timeLabel.zPosition = 100
        cameraNode.addChild(timeLabel)
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = lastUpdate == 0 ? 1.0 / 60.0 : min(currentTime - lastUpdate, 1.0 / 30.0)
        lastUpdate = currentTime

        guard let state = gameState, !raceFinished, !countdownActive else { return }

        if raceStartTime == 0 { raceStartTime = currentTime; lapStartTime = currentTime }
        raceTime = currentTime - raceStartTime

        // Grass slowdown
        if let tm = trackManager {
            let tile = tm.tileTypeAt(position: playerKart.position)
            playerKart.speedMultiplier = tile == .grass ? 0.5 : 1.0
        }

        playerKart.update(dt: dt, steer: state.steerInput, throttle: state.isAccelerating, driftInput: state.isDrifting)

        // Use item
        if state.useItem {
            state.useItem = false
            usePlayerItem()
        }

        // AI update
        for (i, driver) in aiDrivers.enumerated() {
            driver.update(dt: dt)
            // AI item strategy: use immediately
            if let item = aiItems[i] {
                useAIItem(item, driverIndex: i)
                aiItems[i] = nil
            }
        }

        cameraNode.position = playerKart.position
        lapLabel.text = "Lap \(currentLap + 1)/\(totalLaps)"
        timeLabel.text = formatTime(raceTime)
    }

    private func usePlayerItem() {
        guard let item = playerItem else { return }
        playerItem = nil
        DispatchQueue.main.async { self.gameState?.currentItem = "" }

        switch item {
        case .missile:
            let m = Missile(position: playerKart.position, angle: playerKart.zRotation, ownerIsPlayer: true)
            addChild(m)
        case .banana:
            let dir = CGVector(dx: sin(playerKart.zRotation), dy: -cos(playerKart.zRotation))
            let pos = CGPoint(x: playerKart.position.x + dir.dx * 30, y: playerKart.position.y + dir.dy * 30)
            let b = Banana(position: pos)
            addChild(b)
        case .boost:
            let dir = CGVector(dx: -sin(playerKart.zRotation), dy: cos(playerKart.zRotation))
            playerKart.velocity.dx += dir.dx * 500
            playerKart.velocity.dy += dir.dy * 500
        }
    }

    private func useAIItem(_ item: ItemType, driverIndex: Int) {
        let aiKart = aiDrivers[driverIndex].kart
        switch item {
        case .missile:
            let m = Missile(position: aiKart.position, angle: aiKart.zRotation, ownerIsPlayer: false)
            addChild(m)
        case .banana:
            let dir = CGVector(dx: sin(aiKart.zRotation), dy: -cos(aiKart.zRotation))
            let pos = CGPoint(x: aiKart.position.x + dir.dx * 30, y: aiKart.position.y + dir.dy * 30)
            addChild(Banana(position: pos))
        case .boost:
            let dir = CGVector(dx: -sin(aiKart.zRotation), dy: cos(aiKart.zRotation))
            aiKart.velocity.dx += dir.dx * 400
            aiKart.velocity.dy += dir.dy * 400
        }
    }

    func didBegin(_ contact: SKPhysicsContact) {
        let a = contact.bodyA
        let b = contact.bodyB
        handleContact(nodeA: a.node, catA: a.categoryBitMask, nodeB: b.node, catB: b.categoryBitMask)
    }

    private func handleContact(nodeA: SKNode?, catA: UInt32, nodeB: SKNode?, catB: UInt32) {
        // Checkpoint
        if catA == 0x4 || catB == 0x4 {
            let cpNode = catA == 0x4 ? nodeA : nodeB
            let kartNode = catA == 0x1 ? nodeA : nodeB
            if kartNode === playerKart, let name = cpNode?.name, name.hasPrefix("checkpoint_") {
                let idx = Int(name.replacingOccurrences(of: "checkpoint_", with: "")) ?? -1
                handleCheckpoint(index: idx)
            }
        }

        // Item box pickup
        if catA == 0x8 || catB == 0x8 {
            let boxNode = (catA == 0x8 ? nodeA : nodeB) as? ItemBox
            let kartNode = catA == 0x1 ? nodeA : nodeB
            if let box = boxNode, box.isActive {
                box.collect()
                let item = ItemType.allCases.randomElement()!
                if kartNode === playerKart && playerItem == nil {
                    playerItem = item
                    DispatchQueue.main.async { self.gameState?.currentItem = item.name }
                } else {
                    // Check AI karts
                    for (i, driver) in aiDrivers.enumerated() {
                        if kartNode === driver.kart && aiItems[i] == nil {
                            aiItems[i] = item
                            break
                        }
                    }
                }
            }
        }

        // Missile hit
        if catA == 0x10 || catB == 0x10 {
            let missileNode = (catA == 0x10 ? nodeA : nodeB) as? Missile
            let kartNode = catA == 0x1 ? nodeA : nodeB
            if let missile = missileNode, let kart = kartNode as? Kart {
                if (missile.ownerIsPlayer && !kart.isPlayer) || (!missile.ownerIsPlayer && kart.isPlayer) {
                    hitKart(kart)
                    missile.removeFromParent()
                }
            }
        }

        // Banana hit
        if catA == 0x20 || catB == 0x20 {
            let bananaNode = (catA == 0x20 ? nodeA : nodeB)
            let kartNode = catA == 0x1 ? nodeA : nodeB
            if let kart = kartNode as? Kart {
                hitKart(kart)
                bananaNode?.removeFromParent()
            }
        }
    }

    private func hitKart(_ kart: Kart) {
        // Spin and stop
        kart.velocity = .zero
        let spin = SKAction.rotate(byAngle: .pi * 4, duration: 1.0)
        kart.run(spin)
    }

    private func handleCheckpoint(index: Int) {
        guard index == nextCheckpoint else { return }
        nextCheckpoint += 1

        if nextCheckpoint >= checkpointNodes.count {
            nextCheckpoint = 0
            lapStartTime = lastUpdate
            currentLap += 1

            if currentLap >= totalLaps {
                raceFinished = true
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.gameState?.raceTime = self.raceTime
                    self.gameState?.currentLap = self.currentLap
                    self.gameState?.phase = .finished
                }
            }
        }
    }

    private func formatTime(_ t: TimeInterval) -> String {
        let mins = Int(t) / 60
        let secs = Int(t) % 60
        let ms = Int((t - Double(Int(t))) * 100)
        return String(format: "%d:%02d.%02d", mins, secs, ms)
    }
}
