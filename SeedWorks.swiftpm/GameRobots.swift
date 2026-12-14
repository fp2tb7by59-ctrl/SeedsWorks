import Foundation
import SceneKit
import UIKit

// Helper/fighter robot behaviour, split from GameActions.swift.

extension GameModel {

    // MARK: Robots

    func spawnRobot(at position: SCNVector3, id: UUID, kind: RobotKind = .helper, health: Float? = nil, carryKind: ResourceKind? = nil, carryAmount: Int = 0) {
        let accentColors: [UIColor] = [
            UIColor(rgb: 0x2E9E6B),
            UIColor(rgb: 0xE07B39),
            UIColor(rgb: 0x3E7CB1),
            UIColor(rgb: 0x8A5FBF),
            UIColor(rgb: 0xD94F70)
        ]
        let color: UIColor = kind == .fighter ? UIColor(rgb: 0xC0392B) : accentColors[robots.count % accentColors.count]
        let visual: SCNNode = makeRobotVisual(accentColor: color, fighter: kind == .fighter)
        visual.position = position
        let carry: SCNNode = addBox(width: 0.55, height: 0.45, depth: 0.55, color: UIColor(rgb: 0x9A6735), x: 0, y: 1.35, z: 0.72, parent: visual, uniqueMaterial: true)
        carry.isHidden = true
        scene.rootNode.addChildNode(visual)
        let robot: Robot = Robot(id: id, kind: kind, position: position, node: visual, carryNode: carry)
        if let savedHealth = health {
            robot.health = clampFloat(savedHealth, 1, robot.maxHealth)
        }
        robot.bobPhase = Float(robots.count) * 1.7
        if carryAmount > 0 {
            robot.carryKind = carryKind
            robot.carryAmount = carryAmount
            robot.state = .returnHome
        }
        robots.append(robot)
    }

    func robotHome(for robot: Robot) -> SCNVector3 {
        var best: SCNVector3 = corePosition
        var bestDistance: Float = distanceXZ(robot.position, corePosition)
        for building in buildings {
            if building.kind == .storage {
                if let filter = building.filterKind, let carry = robot.carryKind, filter != carry {
                    continue
                }
                let distance: Float = distanceXZ(robot.position, building.position)
                if distance < bestDistance {
                    bestDistance = distance
                    best = building.position
                }
            }
        }
        return best
    }

    func chooseRobotTarget(for robot: Robot) -> ResourceNode? {
        var best: ResourceNode?
        var bestScore: Float = 9999
        for resource in resources.values {
            // Never mix cargo: a loaded robot only tops up the
            // same resource (mixed loads used to transform).
            if robot.carryAmount > 0, let carried = robot.carryKind,
               resource.kind.resource != carried { continue }
            var score: Float = distanceXZ(robot.position, resource.position)
            if score > 95 { continue }
            if helperGuardMode && distanceXZ(resource.position, corePosition) > 40 { continue }
            // Spread robots out instead of sending them all to one tree.
            for other in robots {
                if other !== robot && other.targetID == resource.id {
                    score += 18
                }
            }
            // Slight preference for building materials early on.
            if resource.kind == .crystal {
                score += 12
            }
            if score < bestScore {
                bestScore = score
                best = resource
            }
        }
        return best
    }

    func moveRobot(_ robot: Robot, toward target: SCNVector3, speed: Float, dt: Float) -> Bool {
        let dx: Float = target.x - robot.position.x
        let dz: Float = target.z - robot.position.z
        let distance: Float = sqrtf(dx * dx + dz * dz)
        if distance < 0.15 {
            return true
        }
        robot.heading = atan2f(dx, dz)
        let step: Float = min(distance, speed * dt)
        robot.position.x += dx / distance * step
        robot.position.z += dz / distance * step
        return distance - step < 0.2
    }

    func nearestChargingStation(to position: SCNVector3) -> Building? {
        var best: Building?
        var bestDistance: Float = 9999
        for building in buildings where building.kind == .chargingStation {
            let distance: Float = distanceXZ(position, building.position)
            if distance < bestDistance {
                bestDistance = distance
                best = building
            }
        }
        return best
    }

    func nearestRobot(maxDistance: Float) -> Robot? {
        var best: Robot?
        var bestDistance: Float = maxDistance
        for robot in robots {
            let distance: Float = distanceXZ(playerPosition, robot.position)
            if distance < bestDistance {
                bestDistance = distance
                best = robot
            }
        }
        return best
    }

    /// Robot settings when you look at / stand near a robot.
    func toggleNearestRobotMode() {
        guard let robot = nearestRobot(maxDistance: 6) else {
            showMessage("Stand near a robot to open its settings.")
            return
        }
        if robot.kind == .helper {
            helperGuardMode = !helperGuardMode
            showMessage("🤖 Helper setting: \(helperGuardMode ? "stay near base" : "roam far") · 🔋 \(Int(robot.battery))%")
        } else {
            fighterGuardMode = !fighterGuardMode
            showMessage("🛡️ Fighter setting: \(fighterGuardMode ? "guard the base" : "follow me") · 🔋 \(Int(robot.battery))%")
        }
        saveGame()
    }

    func updateRobots(dt: Float) {
        for robot in robots {
            // Battery: drains while working, robot drives to a
            // Charging Station under 25% and charges there.
            if robot.charging {
                if let station = nearestChargingStation(to: robot.position) {
                    if distanceXZ(robot.position, station.position) > 2.6 {
                        _ = moveRobot(robot, toward: station.position, speed: 4.6, dt: dt)
                    } else if station.powered {
                        robot.battery = min(100, robot.battery + dt * 14)
                    }
                }
                if robot.battery >= 98 {
                    robot.charging = false
                    showMessage("🔋 Robot fully charged!")
                }
                robot.node.position = SCNVector3(x: robot.position.x, y: 0, z: robot.position.z)
                robot.node.eulerAngles.y = robot.heading
                continue
            }
            robot.battery -= dt * (unlockedTech.contains("robotMk2") ? 0.24 : 0.42)
            if robot.battery <= 25 {
                if nearestChargingStation(to: robot.position) != nil {
                    robot.charging = true
                    showMessage("🪫 Robot battery low - going to charge.")
                    continue
                }
                robot.battery = max(0, robot.battery)
                if robot.battery <= 0 {
                    continue
                }
            }
            if robot.kind == .fighter {
                updateFighter(robot, dt: dt)
                continue
            }
            robot.bobPhase += dt * 7
            let bob: Float = abs(sinf(robot.bobPhase)) * 0.09

            switch robot.state {
            case .seek:
                var target: ResourceNode?
                if let targetID = robot.targetID {
                    target = resources[targetID]
                }
                if target == nil {
                    target = chooseRobotTarget(for: robot)
                    robot.targetID = target?.id
                }
                if let resource = target {
                    let arrived: Bool = moveRobot(robot, toward: resource.position, speed: 4.4, dt: dt)
                    if arrived || distanceXZ(robot.position, resource.position) < 1.8 {
                        robot.state = .harvest
                        robot.harvestTimer = 0
                    }
                } else {
                    // Nothing loaded nearby: wait near home.
                    let home: SCNVector3 = robotHome(for: robot)
                    _ = moveRobot(robot, toward: home, speed: 3.2, dt: dt)
                }

            case .harvest:
                guard let targetID = robot.targetID, let resource = resources[targetID] else {
                    robot.state = robot.carryAmount > 0 ? .returnHome : .seek
                    robot.targetID = nil
                    continue
                }
                let dx: Float = resource.position.x - robot.position.x
                let dz: Float = resource.position.z - robot.position.z
                robot.heading = atan2f(dx, dz)
                robot.harvestTimer += dt
                let harvestInterval: Float = unlockedTech.contains("robotMiner") ? 0.55 : 0.85
                if robot.harvestTimer >= harvestInterval {
                    robot.harvestTimer = 0
                    let got: Int = collectFrom(resource: resource, count: 1, byRobot: true)
                    if got > 0 && (robot.carryAmount == 0 || robot.carryKind == resource.kind.resource) {
                        robot.carryKind = resource.kind.resource
                        robot.carryAmount += got
                    }
                    var carryCap: Int = unlockedTech.contains("robotMk2") ? 18 : 10
                    if unlockedTech.contains("robotHauler") { carryCap += 12 }
                    if robot.carryAmount >= carryCap || resources[targetID] == nil {
                        robot.state = .returnHome
                        robot.targetID = nil
                    }
                }

            case .returnHome:
                let home: SCNVector3 = robotHome(for: robot)
                let arrived: Bool = moveRobot(robot, toward: home, speed: 4.8, dt: dt)
                if arrived || distanceXZ(robot.position, home) < 2.9 {
                    if let kind = robot.carryKind, robot.carryAmount > 0 {
                        let accepted: Int = addResourcePartial(kind, robot.carryAmount)
                        robot.carryAmount -= accepted
                        if robot.carryAmount <= 0 {
                            robot.carryAmount = 0
                            robot.carryKind = nil
                            robot.state = .seek
                            checkObjectives()
                        } else {
                            // Storage full: wait here until space is made.
                            robot.harvestTimer += dt
                            if robot.harvestTimer > 6 {
                                robot.harvestTimer = 0
                                showMessage("🤖 A robot is waiting — storage is full. Build a Big Chest 📦")
                            }
                        }
                    } else {
                        robot.state = .seek
                    }
                }
            }

            robot.node.position = SCNVector3(x: robot.position.x, y: bob, z: robot.position.z)
            robot.node.eulerAngles.y = robot.heading
            if robot.carryAmount > 0, let kind = robot.carryKind {
                robot.carryNode.isHidden = false
                if let material = robot.carryNode.geometry?.materials.first {
                    material.diffuse.contents = kind.color
                }
            } else {
                robot.carryNode.isHidden = true
            }
        }
    }
}
