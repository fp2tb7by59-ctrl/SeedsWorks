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
        var newText: String = ""
        if let resource = nearestResource(to: playerPosition, maxDistance: 3.8) {
            newText = "\(resource.kind.resource.icon) Harvest \(resource.kind.title) (\(resource.amount) left)"
        }
        // Only publish on change, so the HUD does not redraw needlessly.
        if newText != nearbyText {
            nearbyText = newText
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
        if result.0 != buildValid {
            buildValid = result.0
        }
        if result.1 != buildHint {
            buildHint = result.1
        }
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
            }
    }

    // MARK: Machines

    func updateMachines(dt: Float) {
        // Power and conveyor positions are computed once per tick,
        // not once per building.
        let powerFactor: Float = hasEnoughPower ? 1.0 : 0.3
        var conveyorPositions: [SCNVector3] = []
        for other in buildings {
            if other.kind == .conveyor {
                conveyorPositions.append(other.position)
            }
        }
        for building in buildings {
            if !building.animationNodesCached {
                building.animationNodesCached = true
                building.movingNode = building.node.childNode(withName: "moving", recursively: true)
                for stripeIndex in 0..<4 {
                    if let stripe = building.node.childNode(withName: "stripe\(stripeIndex)", recursively: false) {
                        building.stripeNodes.append(stripe)
                    }
                }
            }
            // Animate the moving part.
            if let moving = building.movingNode {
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
                    for stripe in building.stripeNodes {
                        stripe.position.z += dt * 1.8
                        if stripe.position.z > 1.45 {
                            stripe.position.z = -1.45
                        }
                    }
                default:
                    break
                }
            }

            var factor: Float = powerFactor
            if building.kind != .conveyor {
                for conveyorPosition in conveyorPositions {
                    if distanceSquaredXZ(building.position, conveyorPosition) <= 64 {
                        factor *= 1.5
                        break
                    }
                }
            }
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
                    // Alternate iron and copper so neither recipe starves.
                    let preferIron: Bool = !building.refineryFlip
                    if preferIron && amount(.ironOre) >= 2 && totalStored < storageCapacity {
                        inventory[.ironOre] = amount(.ironOre) - 2
                        _ = produceResource(.ironPlate, from: building, ignoreCapacity: true)
                        refined = true
                    } else if amount(.copperOre) >= 1 && totalStored < storageCapacity {
                        inventory[.copperOre] = amount(.copperOre) - 1
                        _ = produceResource(.copperWire, from: building, ignoreCapacity: true)
                        _ = produceResource(.copperWire, from: building, ignoreCapacity: true)
                        refined = true
                    } else if amount(.ironOre) >= 2 && totalStored < storageCapacity {
                        inventory[.ironOre] = amount(.ironOre) - 2
                        _ = produceResource(.ironPlate, from: building, ignoreCapacity: true)
                        refined = true
                    }
                    if refined {
                        building.refineryFlip = !building.refineryFlip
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
