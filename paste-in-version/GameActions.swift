import Foundation
import SceneKit
import UIKit

extension GameModel {

    // MARK: Harvesting by hand

    func nearestResource(to position: SCNVector3, maxDistance: Float, kinds: [NodeKind] = []) -> ResourceNode? {
        var best: ResourceNode?
        var bestDistance: Float = maxDistance
        for resource in resources.values {
            if !kinds.isEmpty && !kinds.contains(resource.kind) {
                continue
            }
            let distance: Float = distanceXZ(position, resource.position)
            if distance < bestDistance {
                bestDistance = distance
                best = resource
            }
        }
        return best
    }

    func updateNearbyText() {
        if let resource = nearestResource(to: playerPosition, maxDistance: 3.8) {
            nearbyText = "\(resource.kind.resource.icon) Harvest \(resource.kind.title) (\(resource.amount) left)"
        } else {
            nearbyText = ""
        }
    }

    func harvest() {
        guard phase == .playing else { return }
        guard let resource = nearestResource(to: playerPosition, maxDistance: 3.8) else {
            showMessage("Walk close to a tree, rock or deposit, then tap Harvest.")
            return
        }
        if totalStored >= storageCapacity {
            showMessage("Storage is full! Build a Storage Silo 🛢️")
            return
        }
        let dx: Float = resource.position.x - playerPosition.x
        let dz: Float = resource.position.z - playerPosition.z
        playerHeading = atan2f(dx, dz)
        swingTimer = 0.32
        let toolBonus: Int = resource.kind == .tree ? axeLevel : pickLevel
        collectFrom(resource: resource, count: 1 + toolBonus, byRobot: false)
        checkObjectives()
    }

    @discardableResult
    func collectFrom(resource: ResourceNode, count: Int, byRobot: Bool) -> Int {
        var collected: Int = 0
        for _ in 0..<count {
            if resource.amount <= 0 { break }
            if !byRobot {
                if !addResource(resource.kind.resource, 1) {
                    break
                }
            }
            resource.amount -= 1
            collected += 1
            totalHarvested += 1
        }
        if collected > 0 {
            pulseResource(resource)
            if resource.amount <= 0 {
                remainingResources[resource.id] = 0
                resource.node.removeFromParentNode()
                resources.removeValue(forKey: resource.id)
                if !byRobot {
                    showMessage("\(resource.kind.title) finished. Explore for more!")
                }
            } else {
                remainingResources[resource.id] = resource.amount
            }
        }
        return collected
    }

    func pulseResource(_ resource: ResourceNode) {
        let small: Float = resource.baseScale * 0.92
        let normal: Float = resource.baseScale
        resource.node.removeAllActions()
        let shrink: SCNAction = SCNAction.scale(to: CGFloat(small), duration: 0.07)
        let grow: SCNAction = SCNAction.scale(to: CGFloat(normal), duration: 0.12)
        resource.node.runAction(SCNAction.sequence([shrink, grow]))
    }

    // MARK: Building

    func selectBuilding(_ kind: BuildingKind) {
        if selectedBuilding == kind {
            cancelBuild()
            return
        }
        selectedBuilding = kind
        showBuildMenu = true
        previewRotation = 0
        if let old = previewNode {
            old.removeFromParentNode()
        }
        let ghost: SCNNode = makeBuildingVisual(kind: kind, ghost: true)
        scene.rootNode.addChildNode(ghost)
        previewNode = ghost
        if let base = ghost.childNode(withName: "basePlate", recursively: false) {
            previewBaseMaterial = base.geometry?.materials.first
        }
        updatePreview()
        showMessage("\(kind.icon) \(kind.title): \(kind.detail) Cost \(kind.costText)", seconds: 4)
    }

    func cancelBuild() {
        selectedBuilding = nil
        buildValid = false
        buildHint = ""
        if let ghost = previewNode {
            ghost.removeFromParentNode()
        }
        previewNode = nil
        previewBaseMaterial = nil
    }

    func rotatePreview() {
        previewRotation += Float.pi / 4
        updatePreview()
    }

    func cameraForwardXZ() -> (Float, Float) {
        return (-sinf(cameraYaw), -cosf(cameraYaw))
    }

    func updatePreview() {
        guard let kind = selectedBuilding, let ghost = previewNode else { return }
        let forward: (Float, Float) = cameraForwardXZ()
        var targetX: Float = playerPosition.x + forward.0 * 5.5
        var targetZ: Float = playerPosition.z + forward.1 * 5.5
        // Snap to a friendly 2 metre grid so pieces line up.
        targetX = (targetX / 2).rounded() * 2
        targetZ = (targetZ / 2).rounded() * 2
        previewPosition = SCNVector3(x: targetX, y: 0, z: targetZ)
        ghost.position = previewPosition
        ghost.eulerAngles.y = previewRotation

        let result: (Bool, String) = validatePlacement(kind: kind, at: previewPosition)
        buildValid = result.0
        buildHint = result.1
        if let material = previewBaseMaterial {
            if buildValid {
                material.diffuse.contents = UIColor(rgb: 0x35C759)
                material.emission.contents = UIColor(rgb: 0x35C759)
                material.emission.intensity = 0.55
            } else {
                material.diffuse.contents = UIColor(rgb: 0xE5484D)
                material.emission.contents = UIColor(rgb: 0xE5484D)
                material.emission.intensity = 0.55
            }
        }
    }

    func validatePlacement(kind: BuildingKind, at position: SCNVector3) -> (Bool, String) {
        if !canAfford(kind) {
            return (false, "Need \(kind.costText)")
        }
        if distanceXZ(position, corePosition) < 4.2 {
            return (false, "Too close to the Core")
        }
        if distanceXZ(position, playerPosition) < 2.2 {
            return (false, "Too close to you")
        }
        for building in buildings {
            if distanceXZ(position, building.position) < 3.4 {
                return (false, "Too close to another machine")
            }
        }
        for resource in resources.values {
            if distanceXZ(position, resource.position) < 2.4 {
                return (false, "Blocked by \(resource.kind.title)")
            }
        }
        let required: [NodeKind] = kind.requiredNodeKinds
        if !required.isEmpty {
            var nearbyCount: Int = 0
            var nearestName: String = ""
            var nearestDistance: Float = 999
            for resource in resources.values {
                if required.contains(resource.kind) {
                    let distance: Float = distanceXZ(position, resource.position)
                    if distance <= 9 {
                        nearbyCount += 1
                    }
                    if distance < nearestDistance {
                        nearestDistance = distance
                        nearestName = resource.kind.title
                    }
                }
            }
            if nearbyCount == 0 {
                if nearestName.isEmpty {
                    return (false, "Needs \(required[0].title) within 9m — explore first")
                }
                let metres: Int = Int(nearestDistance.rounded())
                return (false, "Needs \(nearestName) within 9m (nearest \(metres)m)")
            }
            return (true, "✅ \(nearbyCount) resource node(s) in range — tap CONFIRM")
        }
        if kind == .robot {
            return (true, "✅ Your robot will harvest and deliver to storage")
        }
        if kind == .fighterRobot {
            return (true, "✅ Your fighter will follow you and attack enemies")
        }
        if kind == .craftingTable {
            return (true, "✅ Stand near it and tap 🔨 to craft")
        }
        return (true, "✅ Good spot — tap CONFIRM")
    }

    func outputKindForExtractor(kind: BuildingKind, at position: SCNVector3) -> ResourceKind? {
        let required: [NodeKind] = kind.requiredNodeKinds
        if required.isEmpty { return nil }
        if let nearest = nearestResource(to: position, maxDistance: 9.5, kinds: required) {
            return nearest.kind.resource
        }
        return required[0].resource
    }

    func confirmBuild() {
        guard let kind = selectedBuilding else { return }
        updatePreview()
        if !buildValid {
            showMessage(buildHint)
            return
        }
        spendCost(kind)
        totalBuilt += 1

        if kind == .robot || kind == .fighterRobot {
            spawnRobot(at: previewPosition, id: UUID(), kind: kind == .fighterRobot ? .fighter : .helper)
            if kind == .fighterRobot {
                showMessage("🛡️ Fighter Robot online! It follows you and fights lair guards.", seconds: 4)
            } else {
                showMessage("🤖 Robot online! It will harvest and bring resources home.", seconds: 4)
            }
        } else {
            let visual: SCNNode = makeBuildingVisual(kind: kind, ghost: false)
            visual.position = previewPosition
            visual.eulerAngles.y = previewRotation
            scene.rootNode.addChildNode(visual)
            let output: ResourceKind? = outputKindForExtractor(kind: kind, at: previewPosition)
            let building: Building = Building(id: UUID(), kind: kind, position: previewPosition, rotation: previewRotation, outputKind: output, node: visual)
            buildings.append(building)
            if kind == .storage {
                showMessage("🛢️ Storage increased to \(storageCapacity).", seconds: 3)
            } else if kind == .craftingTable {
                showMessage("🔨 Crafting Table placed! Stand near it and tap 🔨 Craft.", seconds: 4)
            } else if kind == .solarPanel {
                showMessage("☀️ Power is now \(powerUsed)/\(powerGenerated).", seconds: 3)
            } else {
                showMessage("\(kind.icon) \(kind.title) built!", seconds: 3)
            }
        }

        checkObjectives()
        saveGame()

        // Stay in build mode for another copy if you can still afford it.
        if canAfford(kind) {
            updatePreview()
        } else {
            cancelBuild()
            showBuildMenu = false
        }
    }

    // MARK: Robots

    func spawnRobot(at position: SCNVector3, id: UUID, kind: RobotKind = .helper, health: Float? = nil) {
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
        let carry: SCNNode = addBox(width: 0.55, height: 0.45, depth: 0.55, color: UIColor(rgb: 0x9A6735), x: 0, y: 1.35, z: 0.72, parent: visual)
        carry.isHidden = true
        scene.rootNode.addChildNode(visual)
        let robot: Robot = Robot(id: id, kind: kind, position: position, node: visual, carryNode: carry)
        if let savedHealth = health {
            robot.health = clampFloat(savedHealth, 1, robot.maxHealth)
        }
        robot.bobPhase = Float(robots.count) * 1.7
        robots.append(robot)
    }

    func robotHome(for robot: Robot) -> SCNVector3 {
        var best: SCNVector3 = corePosition
        var bestDistance: Float = distanceXZ(robot.position, corePosition)
        for building in buildings {
            if building.kind == .storage {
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

    func updateRobots(dt: Float) {
        for robot in robots {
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
                if robot.harvestTimer >= 0.85 {
                    robot.harvestTimer = 0
                    let got: Int = collectFrom(resource: resource, count: 1, byRobot: true)
                    if got > 0 {
                        robot.carryKind = resource.kind.resource
                        robot.carryAmount += got
                    }
                    if robot.carryAmount >= 5 || resources[targetID] == nil {
                        robot.state = .returnHome
                        robot.targetID = nil
                    }
                }

            case .returnHome:
                let home: SCNVector3 = robotHome(for: robot)
                let arrived: Bool = moveRobot(robot, toward: home, speed: 4.8, dt: dt)
                if arrived || distanceXZ(robot.position, home) < 2.9 {
                    if let kind = robot.carryKind, robot.carryAmount > 0 {
                        if addResource(kind, robot.carryAmount) {
                            robot.carryAmount = 0
                            robot.carryKind = nil
                            robot.state = .seek
                            checkObjectives()
                        } else {
                            // Storage full: wait here until space is made.
                            robot.harvestTimer += dt
                            if robot.harvestTimer > 6 {
                                robot.harvestTimer = 0
                                showMessage("🤖 A robot is waiting — storage is full. Build a Silo 🛢️")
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

    // MARK: Machines

    func machineSpeedFactor(for building: Building) -> Float {
        var factor: Float = hasEnoughPower ? 1.0 : 0.3
        if building.kind != .conveyor {
            for other in buildings {
                if other.kind == .conveyor && distanceXZ(building.position, other.position) <= 8 {
                    factor *= 1.5
                    break
                }
            }
        }
        return factor
    }

    func updateMachines(dt: Float) {
        for building in buildings {
            // Animate the moving part.
            if let moving = building.node.childNode(withName: "moving", recursively: true) {
                switch building.kind {
                case .lumberExtractor:
                    moving.eulerAngles.x += dt * 9
                case .stoneMiner, .mineralDrill:
                    moving.eulerAngles.y += dt * 7
                case .refinery:
                    let pulse: Float = 1.0 + sinf(elapsed * 5) * 0.06
                    moving.scale = SCNVector3(x: pulse, y: pulse, z: 1)
                case .conveyor:
                    moving.eulerAngles.x += dt * 5
                    for stripeIndex in 0..<4 {
                        if let stripe = building.node.childNode(withName: "stripe\(stripeIndex)", recursively: false) {
                            stripe.position.z += dt * 1.8
                            if stripe.position.z > 1.45 {
                                stripe.position.z = -1.45
                            }
                        }
                    }
                default:
                    break
                }
            }

            let factor: Float = machineSpeedFactor(for: building)
            building.timer += dt * factor

            switch building.kind {
            case .lumberExtractor:
                if building.timer >= 3.5 {
                    if produceResource(.wood, from: building) {
                        building.timer = 0
                    } else {
                        building.timer = 3.5
                    }
                }
            case .stoneMiner:
                if building.timer >= 4.0 {
                    if produceResource(.stone, from: building) {
                        building.timer = 0
                    } else {
                        building.timer = 4.0
                    }
                }
            case .mineralDrill:
                if building.timer >= 5.0 {
                    let output: ResourceKind = building.outputKind ?? .ironOre
                    if produceResource(output, from: building) {
                        building.timer = 0
                    } else {
                        building.timer = 5.0
                    }
                }
            case .refinery:
                if building.timer >= 4.0 {
                    var refined: Bool = false
                    if amount(.ironOre) >= 2 && totalStored < storageCapacity {
                        inventory[.ironOre] = amount(.ironOre) - 2
                        _ = produceResource(.ironPlate, from: building, ignoreCapacity: true)
                        refined = true
                    } else if amount(.copperOre) >= 1 && totalStored < storageCapacity {
                        inventory[.copperOre] = amount(.copperOre) - 1
                        _ = produceResource(.copperWire, from: building, ignoreCapacity: true)
                        _ = produceResource(.copperWire, from: building, ignoreCapacity: true)
                        refined = true
                    }
                    if refined {
                        totalRefined += 1
                        building.timer = 0
                        checkObjectives()
                    } else {
                        building.timer = 2.0
                    }
                }
            case .storage, .solarPanel, .conveyor, .robot, .fighterRobot, .craftingTable:
                building.timer = 0
            }
        }
    }
}
