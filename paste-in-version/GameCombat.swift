import Foundation
import SceneKit
import UIKit

extension GameModel {

    // MARK: Conveyor transport

    func conveyorForward(_ building: Building) -> (Float, Float) {
        return (sinf(building.rotation), cosf(building.rotation))
    }

    func conveyorStart(_ building: Building) -> SCNVector3 {
        let forward: (Float, Float) = conveyorForward(building)
        return SCNVector3(x: building.position.x - forward.0 * 1.7, y: 1.05, z: building.position.z - forward.1 * 1.7)
    }

    func conveyorEnd(_ building: Building) -> SCNVector3 {
        let forward: (Float, Float) = conveyorForward(building)
        return SCNVector3(x: building.position.x + forward.0 * 1.7, y: 1.05, z: building.position.z + forward.1 * 1.7)
    }

    func nearestStoragePosition(from position: SCNVector3) -> SCNVector3 {
        var best: SCNVector3 = corePosition
        var bestDistance: Float = distanceXZ(position, corePosition)
        for building in buildings {
            if building.kind == .storage {
                let distance: Float = distanceXZ(position, building.position)
                if distance < bestDistance {
                    bestDistance = distance
                    best = building.position
                }
            }
        }
        return best
    }

    /// Machine output rides a nearby conveyor belt (chaining belt to belt)
    /// to the Core / nearest Silo. Without a belt it is delivered directly.
    @discardableResult
    func produceResource(_ kind: ResourceKind, from building: Building, ignoreCapacity: Bool = false) -> Bool {
        var nearestBelt: Building?
        var nearestDistance: Float = 9
        for other in buildings {
            if other.kind == .conveyor {
                let distance: Float = distanceXZ(building.position, other.position)
                if distance < nearestDistance {
                    nearestDistance = distance
                    nearestBelt = other
                }
            }
        }
        guard let firstBelt = nearestBelt, beltItems.count < 60 else {
            return addResource(kind, 1, ignoreCapacity: ignoreCapacity)
        }
        if !ignoreCapacity && totalStored + beltItems.count >= storageCapacity {
            return false
        }

        var waypoints: [SCNVector3] = []
        waypoints.append(SCNVector3(x: building.position.x, y: 1.25, z: building.position.z))
        var visited: Set<UUID> = []
        var currentBelt: Building? = firstBelt
        var hops: Int = 0
        while let belt = currentBelt, hops < 8 {
            visited.insert(belt.id)
            waypoints.append(conveyorStart(belt))
            let end: SCNVector3 = conveyorEnd(belt)
            waypoints.append(end)
            hops += 1
            // Chain into the next belt whose start is near this belt's end.
            var nextBelt: Building?
            var nextDistance: Float = 4.2
            for other in buildings {
                if other.kind == .conveyor && !visited.contains(other.id) {
                    let distance: Float = distanceXZ(end, conveyorStart(other))
                    if distance < nextDistance {
                        nextDistance = distance
                        nextBelt = other
                    }
                }
            }
            currentBelt = nextBelt
        }
        let home: SCNVector3 = nearestStoragePosition(from: building.position)
        waypoints.append(SCNVector3(x: home.x, y: 1.25, z: home.z))

        let itemNode: SCNNode = SCNNode()
        _ = addBox(width: 0.52, height: 0.44, depth: 0.52, color: kind.color, x: 0, y: 0, z: 0, parent: itemNode, emissive: kind == .crystal)
        itemNode.position = waypoints[0]
        scene.rootNode.addChildNode(itemNode)
        let item: BeltItem = BeltItem(kind: kind, node: itemNode, waypoints: waypoints)
        beltItems.append(item)
        return true
    }

    func updateBeltItems(dt: Float) {
        var finished: [BeltItem] = []
        for item in beltItems {
            if item.waypointIndex >= item.waypoints.count {
                finished.append(item)
                continue
            }
            let target: SCNVector3 = item.waypoints[item.waypointIndex]
            let dx: Float = target.x - item.node.position.x
            let dy: Float = target.y - item.node.position.y
            let dz: Float = target.z - item.node.position.z
            let distance: Float = sqrtf(dx * dx + dy * dy + dz * dz)
            let isLast: Bool = item.waypointIndex == item.waypoints.count - 1
            if distance < 0.35 {
                if isLast {
                    if addResource(item.kind, 1) {
                        finished.append(item)
                        checkObjectives()
                    } else {
                        item.waitTimer += dt
                        if item.waitTimer > 6 {
                            item.waitTimer = 0
                            showMessage("📦 Belt items are waiting — storage is full. Build a Silo 🛢️")
                        }
                    }
                } else {
                    item.waypointIndex += 1
                }
                continue
            }
            let speed: Float = 5.2
            let step: Float = min(distance, speed * dt)
            item.node.position = SCNVector3(
                x: item.node.position.x + dx / distance * step,
                y: item.node.position.y + dy / distance * step,
                z: item.node.position.z + dz / distance * step
            )
            item.node.eulerAngles.y += dt * 2.2
        }
        for item in finished {
            item.node.removeFromParentNode()
            beltItems.removeAll { $0 === item }
        }
    }

    // MARK: Player combat

    func nearestEnemy(to position: SCNVector3, maxDistance: Float) -> Enemy? {
        var best: Enemy?
        var bestDistance: Float = maxDistance
        for enemy in enemies {
            let distance: Float = distanceXZ(position, enemy.position)
            if distance < bestDistance {
                bestDistance = distance
                best = enemy
            }
        }
        return best
    }

    func attack() {
        guard phase == .playing else { return }
        if attackCooldown > 0 { return }
        attackCooldown = 0.42
        swingTimer = 0.32
        guard let enemy = nearestEnemy(to: playerPosition, maxDistance: 4.0) else {
            showMessage("⚔️ No enemy in reach. Lair guards protect Rich Crystal Rocks far from spawn.")
            return
        }
        let dx: Float = enemy.position.x - playerPosition.x
        let dz: Float = enemy.position.z - playerPosition.z
        playerHeading = atan2f(dx, dz)
        damageEnemy(enemy, amount: 36 + Float(swordLevel) * 18, from: playerPosition)
    }

    func jump() {
        guard phase == .playing else { return }
        if jumpY <= 0.01 {
            jumpVelocity = 6.4
        }
    }

    func damageEnemy(_ enemy: Enemy, amount: Float, from source: SCNVector3) {
        enemy.health -= amount
        enemy.aggro = true
        // Knockback away from the attacker.
        let dx: Float = enemy.position.x - source.x
        let dz: Float = enemy.position.z - source.z
        let length: Float = max(0.1, sqrtf(dx * dx + dz * dz))
        enemy.position.x += dx / length * 0.85
        enemy.position.z += dz / length * 0.85
        enemy.node.position = enemy.position
        let fraction: Float = clampFloat(enemy.health / enemy.maxHealth, 0, 1)
        enemy.healthBar.scale = SCNVector3(x: max(0.02, fraction), y: 1, z: 1)
        if let material = enemy.healthBar.geometry?.materials.first {
            if fraction < 0.35 {
                material.diffuse.contents = UIColor(rgb: 0xE5484D)
                material.emission.contents = UIColor(rgb: 0xE5484D)
            } else if fraction < 0.65 {
                material.diffuse.contents = UIColor(rgb: 0xFFD166)
                material.emission.contents = UIColor(rgb: 0xFFD166)
            }
        }
        if enemy.health <= 0 {
            killEnemy(enemy)
        }
    }

    func killEnemy(_ enemy: Enemy) {
        enemy.node.removeFromParentNode()
        enemies.removeAll { $0 === enemy }
        enemiesDefeated += 1
        // Loot: scrap resources from the wreck.
        _ = addResource(.ironOre, 3, ignoreCapacity: true)
        _ = addResource(.copperOre, 2, ignoreCapacity: true)
        if let count = lairEnemyCounts[enemy.lairID] {
            lairEnemyCounts[enemy.lairID] = max(0, count - 1)
        }
        var guardsLeft: Int = 0
        for other in enemies {
            if other.lairID == enemy.lairID {
                guardsLeft += 1
            }
        }
        let savedLeft: Int = lairEnemyCounts[enemy.lairID] ?? guardsLeft
        if guardsLeft == 0 && savedLeft == 0 {
            clearLair(enemy.lairID)
        } else {
            showMessage("💥 Guard destroyed! \(max(guardsLeft, savedLeft)) left in this colony. Loot: +3 iron, +2 copper.")
        }
        checkObjectives()
        saveGame()
    }

    func clearLair(_ lairID: String) {
        if clearedLairs.contains(lairID) { return }
        clearedLairs.insert(lairID)
        lairEnemyCounts[lairID] = 0
        if let lair = lairs[lairID] {
            lair.cleared = true
        }
        _ = addResource(.crystal, 4, ignoreCapacity: true)
        _ = addResource(.ironPlate, 2, ignoreCapacity: true)
        showMessage("🏆 Lair cleared! The Rich Crystal Rock is yours. Bonus: +4 💎 +2 plates.", seconds: 5)
        checkObjectives()
    }

    func damagePlayer(damage: Float) {
        if phase != .playing { return }
        playerHealth -= hasArmor ? damage * 0.55 : damage
        hurtTimer = 0
        if playerHealth <= 0 {
            playerHealth = 100
            playerPosition = SCNVector3(x: 0, y: 0, z: 7)
            velocityX = 0
            velocityZ = 0
            let lostWood: Int = amount(.wood) / 10
            let lostStone: Int = amount(.stone) / 10
            inventory[.wood] = amount(.wood) - lostWood
            inventory[.stone] = amount(.stone) - lostStone
            updateCamera(snap: true)
            showMessage("💀 The lair guards got you! You wake up at the Core and drop some wood and stone.", seconds: 5)
            saveGame()
        } else {
            showMessage("❤️ Ouch! Health \(Int(playerHealth))/100 — fighter robots help a lot.", seconds: 2)
        }
    }

    func damageRobot(_ robot: Robot, amount: Float) {
        robot.health -= amount
        if robot.health <= 0 {
            robot.node.removeFromParentNode()
            robots.removeAll { $0 === robot }
            if robot.kind == .fighter {
                showMessage("🛡️💥 Your Fighter Robot was destroyed! Build another in 🎒 Inventory.", seconds: 5)
            } else {
                showMessage("🤖💥 A Helper Robot was destroyed by lair guards!", seconds: 5)
            }
            saveGame()
        }
    }

    // MARK: Enemies

    func updateEnemies(dt: Float) {
        for enemy in enemies {
            enemy.patrolPhase += dt
            if enemy.attackTimer > 0 {
                enemy.attackTimer -= dt
            }

            // Pick the closest target: player or any robot.
            var targetPosition: SCNVector3 = playerPosition
            var targetRobot: Robot?
            var targetDistance: Float = distanceXZ(enemy.position, playerPosition)
            for robot in robots {
                let distance: Float = distanceXZ(enemy.position, robot.position)
                if distance < targetDistance {
                    targetDistance = distance
                    targetPosition = robot.position
                    targetRobot = robot
                }
            }
            let distanceFromHome: Float = distanceXZ(enemy.position, enemy.home)
            let shouldChase: Bool = (enemy.aggro || targetDistance < 15) && distanceFromHome < 30

            if shouldChase {
                if targetDistance > 2.0 {
                    moveEnemy(enemy, toward: targetPosition, speed: 3.7, dt: dt)
                } else {
                    let dx: Float = targetPosition.x - enemy.position.x
                    let dz: Float = targetPosition.z - enemy.position.z
                    enemy.heading = atan2f(dx, dz)
                    if enemy.attackTimer <= 0 {
                        enemy.attackTimer = 1.0
                        enemy.node.position.y = 0.35
                        if let robot = targetRobot {
                            damageRobot(robot, amount: 11)
                        } else {
                            damagePlayer(damage: 9)
                        }
                    }
                }
            } else {
                enemy.aggro = false
                // Patrol in a slow circle around the lair.
                let patrolAngle: Float = enemy.patrolPhase * 0.32
                let patrolTarget: SCNVector3 = SCNVector3(
                    x: enemy.home.x + sinf(patrolAngle) * 4.6,
                    y: 0,
                    z: enemy.home.z + cosf(patrolAngle) * 4.6
                )
                if distanceXZ(enemy.position, patrolTarget) > 0.6 {
                    moveEnemy(enemy, toward: patrolTarget, speed: 1.7, dt: dt)
                }
            }

            let bob: Float = abs(sinf(enemy.patrolPhase * 6)) * 0.07
            enemy.node.position = SCNVector3(x: enemy.position.x, y: bob, z: enemy.position.z)
            enemy.node.eulerAngles.y = enemy.heading
        }
    }

    func moveEnemy(_ enemy: Enemy, toward target: SCNVector3, speed: Float, dt: Float) {
        let dx: Float = target.x - enemy.position.x
        let dz: Float = target.z - enemy.position.z
        let distance: Float = sqrtf(dx * dx + dz * dz)
        if distance < 0.1 { return }
        enemy.heading = atan2f(dx, dz)
        let step: Float = min(distance, speed * dt)
        enemy.position.x += dx / distance * step
        enemy.position.z += dz / distance * step
    }

    // MARK: Fighter robots

    func updateFighter(_ robot: Robot, dt: Float) {
        robot.bobPhase += dt * 7
        if robot.attackTimer > 0 {
            robot.attackTimer -= dt
        }
        let bob: Float = abs(sinf(robot.bobPhase)) * 0.09

        if let enemy = nearestEnemy(to: robot.position, maxDistance: 22) {
            let distance: Float = distanceXZ(robot.position, enemy.position)
            if distance > 2.1 {
                _ = moveRobot(robot, toward: enemy.position, speed: 5.4, dt: dt)
            } else {
                let dx: Float = enemy.position.x - robot.position.x
                let dz: Float = enemy.position.z - robot.position.z
                robot.heading = atan2f(dx, dz)
                if robot.attackTimer <= 0 {
                    robot.attackTimer = 0.85
                    damageEnemy(enemy, amount: 24, from: robot.position)
                }
            }
        } else {
            // Formation follow: each fighter takes a slot beside/behind you.
            var fighterIndex: Int = 0
            for other in robots {
                if other === robot { break }
                if other.kind == .fighter { fighterIndex += 1 }
            }
            let side: Float = fighterIndex % 2 == 0 ? -2.6 : 2.6
            let back: Float = 2.2 + Float(fighterIndex / 2) * 2.0
            let forwardX: Float = sinf(playerHeading)
            let forwardZ: Float = cosf(playerHeading)
            let rightX: Float = cosf(playerHeading)
            let rightZ: Float = -sinf(playerHeading)
            let anchor: SCNVector3 = fighterGuardMode ? corePosition : playerPosition
            let followTarget: SCNVector3 = SCNVector3(
                x: anchor.x - forwardX * back + rightX * side,
                y: 0,
                z: anchor.z - forwardZ * back + rightZ * side
            )
            let distance: Float = distanceXZ(robot.position, followTarget)
            if distance > 0.7 {
                let speed: Float = distance > 14 ? 9.5 : 5.6
                _ = moveRobot(robot, toward: followTarget, speed: speed, dt: dt)
            } else {
                robot.heading = playerHeading
            }
        }

        robot.node.position = SCNVector3(x: robot.position.x, y: bob, z: robot.position.z)
        robot.node.eulerAngles.y = robot.heading
        robot.carryNode.isHidden = true
    }
}
