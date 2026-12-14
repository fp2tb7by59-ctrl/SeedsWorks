import Foundation
import SceneKit
import UIKit

// Strict connection system (v8). Items only travel when every link is
// physically connected: machine OUTPUT port -> belt start -> belt end
// -> next belt start -> ... -> chest/Core/refinery INPUT/generator
// INPUT. No more delivering without a proper connection.

extension GameModel {

    func forwardXZ(rotation: Float) -> (Float, Float) {
        return (sinf(rotation), cosf(rotation))
    }

    /// Where items leave a machine: the back (-forward) for extractors
    /// and refinery, any side for a chest.
    func outputPort(_ building: Building) -> SCNVector3 {
        let forward: (Float, Float) = forwardXZ(rotation: building.rotation)
        return SCNVector3(x: building.position.x - forward.0 * 2.0, y: 1.05,
                          z: building.position.z - forward.1 * 2.0)
    }

    /// Where items enter: front (+forward) hopper for refinery and
    /// generator, centre for chest/Core.
    func inputPort(_ building: Building) -> SCNVector3 {
        let forward: (Float, Float) = forwardXZ(rotation: building.rotation)
        return SCNVector3(x: building.position.x + forward.0 * 2.0, y: 1.05,
                          z: building.position.z + forward.1 * 2.0)
    }

    /// The belt properly connected to a machine's output, if any.
    /// Belt start must touch the output port and point away.
    func connectedOutputBelt(from building: Building) -> Building? {
        var best: Building?
        var bestDistance: Float = 1.9
        let port: SCNVector3 = building.kind == .storage ? building.position : outputPort(building)
        if building.kind == .storage { bestDistance = 4.6 }
        for other in buildings where other.kind == .conveyor {
            let distance: Float = distanceXZ(port, conveyorStart(other))
            if distance >= bestDistance { continue }
            let beltForward: (Float, Float) = conveyorForward(other)
            if building.kind == .storage {
                let dx: Float = other.position.x - building.position.x
                let dz: Float = other.position.z - building.position.z
                let length: Float = max(0.1, sqrtf(dx * dx + dz * dz))
                if (beltForward.0 * dx + beltForward.1 * dz) / length < 0.3 { continue }
            } else {
                let machineForward: (Float, Float) = forwardXZ(rotation: building.rotation)
                // Belt must carry items AWAY from the machine (backwards
                // relative to where the machine faces).
                if beltForward.0 * -machineForward.0 + beltForward.1 * -machineForward.1 < 0.45 { continue }
            }
            bestDistance = distance
            best = other
        }
        return best
    }

    struct BeltPath {
        var waypoints: [SCNVector3]
        var destination: Building?
        var destinationIsCore: Bool
    }

    /// Follow a belt chain link by link. Returns nil when the chain
    /// ends in mid-air: nothing is delivered without a destination.
    func beltPath(from firstBelt: Building, kind: ResourceKind, excluding excluded: Building? = nil) -> BeltPath? {
        var waypoints: [SCNVector3] = []
        var visited: Set<UUID> = []
        var current: Building? = firstBelt
        var hops: Int = 0
        while let belt = current, hops < 14 {
            visited.insert(belt.id)
            waypoints.append(conveyorStart(belt))
            let end: SCNVector3 = conveyorEnd(belt)
            waypoints.append(end)
            hops += 1
            // Destination touching this belt's end?
            for other in buildings where other !== excluded {
                if other.kind == .storage && distanceXZ(end, other.position) < 3.6 {
                    if let filter = other.filterKind, filter != kind { continue }
                    waypoints.append(SCNVector3(x: other.position.x, y: 1.4, z: other.position.z))
                    return BeltPath(waypoints: waypoints, destination: other, destinationIsCore: false)
                }
                if (other.kind == .refinery || other.kind == .generator
                    || other.kind == .sawmill || other.kind == .crusher
                    || other.kind == .trainStation || other.kind == .gearCrafter)
                    && distanceXZ(end, inputPort(other)) < 2.0 {
                    waypoints.append(inputPort(other))
                    return BeltPath(waypoints: waypoints, destination: other, destinationIsCore: false)
                }
            }
            if distanceXZ(end, corePosition) < 4.4 {
                waypoints.append(SCNVector3(x: corePosition.x, y: 1.4, z: corePosition.z))
                return BeltPath(waypoints: waypoints, destination: nil, destinationIsCore: true)
            }
            // Next belt whose start touches this belt's end.
            var next: Building?
            var nextDistance: Float = 1.9
            for other in buildings where other.kind == .conveyor && !visited.contains(other.id) {
                let distance: Float = distanceXZ(end, conveyorStart(other))
                if distance < nextDistance {
                    nextDistance = distance
                    next = other
                }
            }
            current = next
        }
        return nil
    }

    func spawnBeltItem(kind: ResourceKind, path: BeltPath, start: SCNVector3) {
        var waypoints: [SCNVector3] = [start]
        waypoints.append(contentsOf: path.waypoints)
        let itemNode: SCNNode = SCNNode()
        _ = addBox(width: 0.52, height: 0.44, depth: 0.52, color: kind.color, x: 0, y: 0, z: 0, parent: itemNode, emissive: kind == .crystal)
        itemNode.position = waypoints[0]
        scene.rootNode.addChildNode(itemNode)
        let item: BeltItem = BeltItem(kind: kind, node: itemNode, waypoints: waypoints)
        item.destinationID = path.destination?.id
        item.destinationIsCore = path.destinationIsCore
        beltItems.append(item)
    }

    /// Deliver a finished belt item to its real destination.
    func deliverBeltItem(_ item: BeltItem) -> Bool {
        if item.destinationIsCore {
            return addResource(item.kind, 1)
        }
        guard let id = item.destinationID,
              let destination = buildings.first(where: { $0.id == id }) else {
            // Destination demolished mid-ride: item waits at the belt
            // end. No delivery without a proper connection (playtest
            // found this teleporting into storage).
            return false
        }
        switch destination.kind {
        case .refinery:
            if item.kind == .ironOre { destination.inputIron += 1; return true }
            if item.kind == .copperOre { destination.inputCopper += 1; return true }
            if item.kind == .coal { destination.inputCoal += 1; return true }
            if item.kind == .goldOre { destination.inputGold += 1; return true }
            return addResource(item.kind, 1)
        case .generator:
            if item.kind == .coal { destination.fuel += 1; return true }
            return addResource(item.kind, 1)
        case .sawmill:
            if item.kind == .wood { destination.inputWood += 1; return true }
            return addResource(item.kind, 1)
        case .crusher:
            if item.kind == .stone { destination.inputStone += 1; return true }
            return addResource(item.kind, 1)
        case .gearCrafter:
            if item.kind == .ironPlate { destination.inputIron += 1; return true }
            if item.kind == .copperWire { destination.inputCopper += 1; return true }
            return addResource(item.kind, 1)
        case .trainStation:
            if destination.bufferKind == nil || destination.bufferKind == item.kind {
                destination.bufferKind = item.kind
                destination.buffer += 1
                return true
            }
            return false
        default:
            if let filter = destination.filterKind, filter != item.kind {
                return addResource(item.kind, 1, ignoreCapacity: true)
            }
            return addResource(item.kind, 1)
        }
    }
}
