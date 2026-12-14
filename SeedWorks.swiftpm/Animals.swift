import Foundation
import SceneKit
import UIKit

// Animals (v15): sheep wander meadows, shear them for wool.

final class Sheep {
    let id: UUID
    var position: SCNVector3
    var target: SCNVector3
    var heading: Float = 0
    var waitTimer: Float = 0
    var woolReady: Bool = true
    var woolTimer: Float = 0
    let node: SCNNode
    let woolNode: SCNNode
    init(id: UUID, position: SCNVector3, node: SCNNode, woolNode: SCNNode) {
        self.id = id
        self.position = position
        self.target = position
        self.node = node
        self.woolNode = woolNode
    }
}

extension GameModel {

    func makeSheepVisual() -> (SCNNode, SCNNode) {
        let root: SCNNode = SCNNode()
        let wool: SCNNode = SCNNode()
        root.addChildNode(wool)
        // Body stays when sheared; only the fluffy puffs hide.
        _ = addBox(width: 0.95, height: 0.7, depth: 1.35, color: UIColor(rgb: 0xD8CFC2), x: 0, y: 0.9, z: 0, parent: root)
        _ = addBox(width: 1.15, height: 0.85, depth: 1.55, color: UIColor(rgb: 0xF5F2EA), x: 0, y: 0.95, z: 0, parent: wool)
        for puffIndex in 0..<5 {
            let angle: Float = Float(puffIndex) * 1.26
            _ = addSphere(radius: 0.34, color: UIColor(rgb: 0xFFFFFF),
                          x: sinf(angle) * 0.42, y: 1.32, z: cosf(angle) * 0.55, parent: wool)
        }
        _ = addBox(width: 0.55, height: 0.55, depth: 0.6, color: UIColor(rgb: 0x4A4038), x: 0, y: 1.05, z: 1.05, parent: root)
        _ = addSphere(radius: 0.11, color: UIColor(rgb: 0xFFFFFF), x: -0.16, y: 1.18, z: 1.36, parent: root, emissive: true)
        _ = addSphere(radius: 0.11, color: UIColor(rgb: 0xFFFFFF), x: 0.16, y: 1.18, z: 1.36, parent: root, emissive: true)
        for legX: Float in [-0.38, 0.38] {
            for legZ: Float in [-0.55, 0.55] {
                _ = addBox(width: 0.2, height: 0.65, depth: 0.2, color: UIColor(rgb: 0x4A4038), x: legX, y: 0.32, z: legZ, parent: root)
            }
        }
        return (root, wool)
    }

    func spawnSheepNearPlayerIfNeeded() {
        if sheep.count >= 8 { return }
        if Float.random(in: 0..<1) > 0.25 { return }
        let angle: Float = Float.random(in: 0..<(Float.pi * 2))
        let distance: Float = Float.random(in: 28...48)
        let position: SCNVector3 = SCNVector3(x: playerPosition.x + sinf(angle) * distance, y: 0,
                                              z: playerPosition.z + cosf(angle) * distance)
        if distanceXZ(position, corePosition) < 12 { return }
        let visual: (SCNNode, SCNNode) = makeSheepVisual()
        visual.0.position = position
        scene.rootNode.addChildNode(visual.0)
        sheep.append(Sheep(id: UUID(), position: position, node: visual.0, woolNode: visual.1))
    }

    func updateSheep(dt: Float) {
        sheepTimer += dt
        if sheepTimer > 6 {
            sheepTimer = 0
            spawnSheepNearPlayerIfNeeded()
        }
        for animal in sheep {
            if !animal.woolReady {
                animal.woolTimer -= dt
                if animal.woolTimer <= 0 {
                    animal.woolReady = true
                    animal.woolNode.isHidden = false
                }
            }
            animal.waitTimer -= dt
            let distance: Float = distanceXZ(animal.position, animal.target)
            if distance < 0.6 || animal.waitTimer <= 0 {
                animal.waitTimer = Float.random(in: 2...6)
                animal.target = SCNVector3(x: animal.position.x + Float.random(in: -9...9), y: 0,
                                           z: animal.position.z + Float.random(in: -9...9))
            } else {
                let dx: Float = animal.target.x - animal.position.x
                let dz: Float = animal.target.z - animal.position.z
                let length: Float = max(0.001, sqrtf(dx * dx + dz * dz))
                animal.position.x += dx / length * dt * 1.15
                animal.position.z += dz / length * dt * 1.15
                animal.heading = atan2f(dx, dz)
            }
            animal.node.position = animal.position
            animal.node.eulerAngles.y = animal.heading
        }
        sheep.removeAll { animal in
            if distanceXZ(animal.position, playerPosition) > 95 {
                animal.node.removeFromParentNode()
                return true
            }
            return false
        }
    }

    func nearestSheep(maxDistance: Float) -> Sheep? {
        var best: Sheep?
        var bestDistance: Float = maxDistance
        for animal in sheep {
            let distance: Float = distanceXZ(playerPosition, animal.position)
            if distance < bestDistance {
                bestDistance = distance
                best = animal
            }
        }
        return best
    }

    func shearSheep() {
        guard let animal = nearestSheep(maxDistance: 4.5) else {
            showMessage("Stand near a sheep to shear it.")
            return
        }
        if !animal.woolReady {
            showMessage("This sheep needs time to grow wool back.")
            return
        }
        animal.woolReady = false
        animal.woolTimer = 75
        animal.woolNode.isHidden = true
        let count: Int = Int.random(in: 2...3)
        _ = addResource(.wool, count, ignoreCapacity: true)
        totalWoolSheared += count
        showMessage("Sheared \(count) wool. Beds and wool armor need it!")
        saveGame()
    }
}
