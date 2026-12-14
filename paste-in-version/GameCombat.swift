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

    func nearestStoragePosition(from position: SCNVector3, excluding excluded: Building? = nil) -> SCNVector3 {
        var best: SCNVector3 = corePosition
        var bestDistance: Float = distanceXZ(position, corePosition)
        for building in buildings {
            if building.kind == .storage && building !== excluded {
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
    /// to the Core / nearest Big Chest. Without a belt it is delivered directly.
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
            // No belt: output waits in the machine's crate. It only
            // counts once a belt delivers it to a chest/Core, or the
            // player collects it by hand with Harvest.
            if building.buffer >= 10 { return false }
            if building.bufferKind != nil && building.bufferKind != kind && building.buffer > 0 {
                return false
            }
            building.bufferKind = kind
            building.buffer += 1
            return true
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
        let home: SCNVector3 = nearestStoragePosition(from: waypoints.last ?? building.position)
        waypoints.append(SCNVector3(x: home.x, y: 1.25, z: home.z))

        let itemNode: SCNNode = SCNNode()
        _ = addBox(width: 0.52, height: 0.44, depth: 0.52, color: kind.color, x: 0, y: 0, z: 0, parent: itemNode, emissive: kind == .crystal)
        itemNode.position = waypoints[0]
        scene.rootNode.addChildNode(itemNode)
        let item: BeltItem = BeltItem(kind: kind, node: itemNode, waypoints: waypoints)
        beltItems.append(item)
        return true
    }

    /// Big Chest output: a conveyor whose start is next to the chest
    /// (belt pointing away from it) pulls one stored item out and
    /// carries it to the Core or another chest. Input is the reverse:
    /// any belt chain ending near a chest delivers into it, and helper
    /// robots already drop their cargo at the nearest chest.
    func chestOutput(from chest: Building) {
        if beltItems.count >= 60 { return }
        // Never pull items out if they could not be deposited again:
        // that would strand them on the belt when storage is full.
        if totalStored + beltItems.count >= storageCapacity { return }
        var outputBelt: Building?
        var bestDistance: Float = 4.5
        for other in buildings {
            if other.kind == .conveyor {
                let distance: Float = distanceXZ(chest.position, conveyorStart(other))
                // The belt must point AWAY from the chest, not just pass by.
                let forward: (Float, Float) = conveyorForward(other)
                let toBeltX: Float = other.position.x - chest.position.x
                let toBeltZ: Float = other.position.z - chest.position.z
                let toBeltLength: Float = max(0.1, sqrtf(toBeltX * toBeltX + toBeltZ * toBeltZ))
                let pointingAway: Bool = (forward.0 * toBeltX + forward.1 * toBeltZ) / toBeltLength > 0.3
                if pointingAway && distance < bestDistance {
                    bestDistance = distance
                    outputBelt = other
                }
            }
        }
        guard let firstBelt = outputBelt else { return }
        // Take the most plentiful stored resource, keep crystal safe.
        var chosen: ResourceKind?
        var chosenAmount: Int = 0
        for kind in ResourceKind.allCases {
            if kind == .crystal { continue }
            if amount(kind) > chosenAmount {
                chosenAmount = amount(kind)
                chosen = kind
            }
        }
        guard let kind = chosen, chosenAmount > 0 else { return }
        inventory[kind] = amount(kind) - 1

        var waypoints: [SCNVector3] = []
        waypoints.append(SCNVector3(x: chest.position.x, y: 1.6, z: chest.position.z))
        var visited: Set<UUID> = []
        var currentBelt: Building? = firstBelt
        var hops: Int = 0
        while let belt = currentBelt, hops < 8 {
            visited.insert(belt.id)
            waypoints.append(conveyorStart(belt))
            let end: SCNVector3 = conveyorEnd(belt)
            waypoints.append(end)
            hops += 1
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
        let home: SCNVector3 = nearestStoragePosition(from: waypoints.last ?? chest.position, excluding: chest)
        waypoints.append(SCNVector3(x: home.x, y: 1.4, z: home.z))

        let itemNode: SCNNode = SCNNode()
        _ = addBox(width: 0.52, height: 0.44, depth: 0.52, color: kind.color, x: 0, y: 0, z: 0, parent: itemNode, emissive: kind == .crystal)
        itemNode.position = waypoints[0]
        scene.rootNode.addChildNode(itemNode)
        beltItems.append(BeltItem(kind: kind, node: itemNode, waypoints: waypoints))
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
                            showMessage("📦 Belt items are waiting — storage is full. Build a Big Chest 📦")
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

}
