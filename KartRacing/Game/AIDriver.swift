import SpriteKit

class AIDriver {
    let kart: Kart
    let waypoints: [CGPoint]
    var currentWaypointIndex: Int = 0
    let maxSpeed: CGFloat
    let steeringSensitivity: CGFloat

    init(kart: Kart, waypoints: [CGPoint], difficulty: CGFloat = 1.0) {
        self.kart = kart
        self.waypoints = waypoints
        self.maxSpeed = 250 * difficulty
        self.steeringSensitivity = 3.5 * difficulty
    }

    func update(dt: TimeInterval) {
        guard !waypoints.isEmpty else { return }

        let target = waypoints[currentWaypointIndex]
        let dx = target.x - kart.position.x
        let dy = target.y - kart.position.y
        let dist = hypot(dx, dy)

        // Advance waypoint if close enough
        if dist < 60 {
            currentWaypointIndex = (currentWaypointIndex + 1) % waypoints.count
        }

        // Calculate desired angle
        let desiredAngle = atan2(-dx, dy)
        var angleDiff = desiredAngle - kart.zRotation
        // Normalize to [-pi, pi]
        while angleDiff > .pi { angleDiff -= 2 * .pi }
        while angleDiff < -.pi { angleDiff += 2 * .pi }

        // Steer
        let steer: CGFloat = max(-1, min(1, angleDiff * 2))

        // Throttle: slow down on sharp turns
        let turnFactor = 1.0 - min(abs(angleDiff) / .pi, 0.6)
        let throttle = true

        // Apply speed limit based on turn
        kart.speedMultiplier = turnFactor

        kart.update(dt: dt, steer: steer, throttle: throttle, driftInput: false)
    }
}
