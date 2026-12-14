import Foundation
import SceneKit
import UIKit

// Tree seeds and organized tree farms: punch trees for seeds, plant
// them on a neat 3m grid so farms grow in straight rows.

extension GameModel {

    func makeSaplingVisual() -> SCNNode {
        let root: SCNNode = SCNNode()
        _ = addCylinder(radius: 0.09, height: 0.9, color: UIColor(rgb: 0x7A4E2A), x: 0, y: 0.45, z: 0, parent: root)
        _ = addSphere(radius: 0.55, color: UIColor(rgb: 0x5FAE4E), x: 0, y: 1.25, z: 0, parent: root)
        _ = addSphere(radius: 0.38, color: UIColor(rgb: 0x74C463), x: 0.35, y: 1.0, z: 0.2, parent: root)
        _ = addSphere(radius: 0.12, color: UIColor(rgb: 0xFFE08A), x: 0, y: 1.75, z: 0, parent: root, emissive: true)
        // Little soil mound so planted rows are easy to see.
        let mound: SCNNode = addSphere(radius: 0.65, color: UIColor(rgb: 0x5C4028), x: 0, y: 0.02, z: 0, parent: root)
        mound.scale = SCNVector3(x: 1, y: 0.22, z: 1)
        return root
    }

    func plantSeed() {
        guard phase == .playing else { return }
        if amount(.treeSeed) <= 0 {
            showMessage("🌱 No tree seeds. Punch trees to find seeds!")
            return
        }
        let forward: (Float, Float) = cameraForwardXZ()
        var targetX: Float = playerPosition.x + forward.0 * 3
        var targetZ: Float = playerPosition.z + forward.1 * 3
        // Snap to a 3m farm grid: planted trees line up in neat rows.
        targetX = (targetX / 2).rounded() * 2
        targetZ = (targetZ / 2).rounded() * 2
        let spot: SCNVector3 = SCNVector3(x: targetX, y: 0, z: targetZ)
        if distanceXZ(spot, playerPosition) < 1.2 {
            showMessage("🌱 Too close to you - step back a little.")
            return
        }
        for tree in plantedTrees {
            if distanceXZ(spot, tree.position) < 2.4 {
                showMessage("🌱 A tree is already growing there.")
                return
            }
        }
        for resource in resources.values {
            if distanceXZ(spot, resource.position) < 2.2 {
                showMessage("🌱 Blocked by \(resource.kind.title).")
                return
            }
        }
        for building in buildings {
            if distanceXZ(spot, building.position) < 2.6 {
                showMessage("🌱 Blocked by \(building.kind.title).")
                return
            }
        }
        inventory[.treeSeed] = amount(.treeSeed) - 1
        let visual: SCNNode = makeSaplingVisual()
        visual.position = spot
        visual.scale = SCNVector3(x: 0.45, y: 0.45, z: 0.45)
        scene.rootNode.addChildNode(visual)
        plantedTrees.append(PlantedTree(id: UUID(), position: spot, growth: 0, node: visual))
        totalPlanted += 1
        showMessage("🌱 Planted! It grows into a tree in about 3 minutes. Plant in rows for a tree farm.")
        saveGame()
    }

    func spawnPlantedTree(id: UUID, position: SCNVector3, growth: Float) {
        if growth >= 1 {
            growIntoTree(id: id, position: position)
            return
        }
        let visual: SCNNode = makeSaplingVisual()
        visual.position = position
        let scale: Float = 0.45 + growth * 1.5
        visual.scale = SCNVector3(x: scale, y: scale, z: scale)
        scene.rootNode.addChildNode(visual)
        plantedTrees.append(PlantedTree(id: id, position: position, growth: growth, node: visual))
    }

    func growIntoTree(id: UUID, position: SCNVector3) {
        var rng: SeedRNG = SeedRNG(seed: UInt64(bitPattern: Int64(id.hashValue)))
        let visual: SCNNode = makeResourceVisual(kind: .tree, rng: &rng)
        visual.position = position
        scene.rootNode.addChildNode(visual)
        let nodeID: String = "planted-\(id.uuidString)"
        let resource: ResourceNode = ResourceNode(id: nodeID, kind: .tree, amount: 14, position: position, node: visual, chunk: chunkKey(for: position), baseScale: 1)
        resources[nodeID] = resource
    }

    func updatePlantedTrees(dt: Float) {
        var grown: [PlantedTree] = []
        for tree in plantedTrees {
            var rate: Float = dt / 180
            for building in buildings where building.kind == .sprinkler && building.powered {
                if distanceXZ(tree.position, building.position) < 12 {
                    rate *= 3
                    break
                }
            }
            if hasVillagerJob(.farmer) { rate *= 1.5 }
            if weather == .rain || weather == .storm { rate *= 1.8 }
            if isWinter { rate *= 0.45 }
            tree.growth += rate
            if tree.growth >= 1 {
                grown.append(tree)
            } else {
                let scale: Float = 0.45 + tree.growth * 1.5
                tree.node.scale = SCNVector3(x: scale, y: scale, z: scale)
            }
        }
        for tree in grown {
            tree.node.removeFromParentNode()
            plantedTrees.removeAll { $0 === tree }
            growIntoTree(id: tree.id, position: tree.position)
            showMessage("🌳 A planted tree grew up! Harvest it or face an extractor at it.")
            saveGame()
        }
    }
}
