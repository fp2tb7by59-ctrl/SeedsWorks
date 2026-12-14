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
        return SCNVector3(x: building.position.x - forward.0 * 2.0, y: 1.05, z: building.position.z - forward.1 * 2.0)
    }

    func conveyorEnd(_ building: Building) -> SCNVector3 {
        let forward: (Float, Float) = conveyorForward(building)
        return SCNVector3(x: building.position.x + forward.0 * 2.0, y: 1.05, z: building.position.z + forward.1 * 2.0)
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

    /// Machine output only travels on a PROPERLY connected belt
    /// chain (output port -> belts -> chest/Core/input). Otherwise
    /// it waits in the machine's crate for hand collection.
    @discardableResult
    func produceResource(_ kind: ResourceKind, from building: Building, ignoreCapacity: Bool = false) -> Bool {
        if let firstBelt = connectedOutputBelt(from: building),
           beltItems.count < 60,
           let path = beltPath(from: firstBelt, kind: kind) {
            if !ignoreCapacity && totalStored + beltItems.count >= storageCapacity
                && path.destination?.kind != .refinery && path.destination?.kind != .generator {
                return false
            }
            spawnBeltItem(kind: kind, path: path,
                          start: SCNVector3(x: building.position.x, y: 1.25, z: building.position.z))
            return true
        }
        if building.buffer >= 10 { return false }
        if building.bufferKind != nil && building.bufferKind != kind && building.buffer > 0 {
            return false
        }
        building.bufferKind = kind
        building.buffer += 1
        return true
    }

    /// Big Chest output: a belt connected to the chest and pointing
    /// away pulls one stored item out along a connected chain.
    func chestOutput(from chest: Building) {
        if beltItems.count >= 60 { return }
        if totalStored + beltItems.count >= storageCapacity { return }
        guard let firstBelt = connectedOutputBelt(from: chest) else { return }
        var chosen: ResourceKind?
        var chosenAmount: Int = 0
        if let filter = chest.filterKind {
            if amount(filter) > 0 { chosen = filter; chosenAmount = amount(filter) }
        } else {
            for kind in ResourceKind.allCases {
                if kind == .crystal || kind == .treeSeed { continue }
                if amount(kind) > chosenAmount {
                    chosenAmount = amount(kind)
                    chosen = kind
                }
            }
        }
        guard let kind = chosen, chosenAmount > 0 else { return }
        guard let path = beltPath(from: firstBelt, kind: kind, excluding: chest) else { return }
        inventory[kind] = amount(kind) - 1
        spawnBeltItem(kind: kind, path: path,
                      start: SCNVector3(x: chest.position.x, y: 1.6, z: chest.position.z))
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
                    if deliverBeltItem(item) {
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
            let speed: Float = unlockedTech.contains("fastBelts") ? 8.3 : 5.2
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
