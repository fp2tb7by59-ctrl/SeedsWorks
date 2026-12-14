import Foundation
import SceneKit
import UIKit

// Robot/enemy/villager visuals, split from EntityVisuals (v19.1)
// so each file compiles fast in Swift Playground.

extension GameModel {
    func makeRobotVisual(accentColor: UIColor, fighter: Bool = false) -> SCNNode {
        let root: SCNNode = SCNNode()
        // Rolling base and body
        let wheel: SCNNode = addCylinder(radius: 0.42, height: 0.55, color: UIColor(rgb: 0x2B3138), x: 0, y: 0.42, z: 0, parent: root)
        wheel.eulerAngles.z = Float.pi / 2
        _ = addBox(width: 0.95, height: 0.85, depth: 0.78, color: UIColor(rgb: 0xE8EDF1), x: 0, y: 1.12, z: 0, parent: root)
        _ = addBox(width: 0.98, height: 0.24, depth: 0.8, color: accentColor, x: 0, y: 0.82, z: 0, parent: root)
        _ = addSphere(radius: 0.14, color: UIColor(rgb: 0x63E6BE), x: 0, y: 1.22, z: 0.42, parent: root, emissive: true)
        // Arms
        let leftArm: SCNNode = addBox(width: 0.22, height: 0.75, depth: 0.26, color: UIColor(rgb: 0xB9C2CC), x: -0.62, y: 1.12, z: 0.12, parent: root)
        leftArm.eulerAngles.x = -0.45
        let rightArm: SCNNode = addBox(width: 0.22, height: 0.75, depth: 0.26, color: UIColor(rgb: 0xB9C2CC), x: 0.62, y: 1.12, z: 0.12, parent: root)
        rightArm.eulerAngles.x = -0.45
        // Head with one big friendly eye (front is +Z)
        _ = addBox(width: 0.85, height: 0.68, depth: 0.72, color: UIColor(rgb: 0x39434D), x: 0, y: 1.92, z: 0, parent: root)
        _ = addSphere(radius: 0.21, color: UIColor(rgb: 0x8FD8F2), x: 0, y: 1.98, z: 0.38, parent: root, emissive: true)
        _ = addSphere(radius: 0.09, color: UIColor(rgb: 0x16202A), x: 0, y: 1.98, z: 0.55, parent: root)
        _ = addCylinder(radius: 0.05, height: 0.55, color: UIColor(rgb: 0xB9C2CC), x: 0.28, y: 2.5, z: 0, parent: root)
        _ = addSphere(radius: 0.13, color: UIColor(rgb: 0xFFE08A), x: 0.28, y: 2.84, z: 0, parent: root, emissive: true)
        if fighter {
            // Armour plates, shield and zap blaster.
            _ = addBox(width: 1.08, height: 0.95, depth: 0.22, color: UIColor(rgb: 0x8A2F2B), x: 0, y: 1.18, z: 0.48, parent: root)
            _ = addBox(width: 0.95, height: 0.3, depth: 0.85, color: UIColor(rgb: 0x5B6670), x: 0, y: 2.38, z: 0, parent: root)
            _ = addBox(width: 0.16, height: 1.05, depth: 0.85, color: UIColor(rgb: 0xB9C2CC), x: -0.82, y: 1.25, z: 0.25, parent: root)
            _ = addBox(width: 0.2, height: 0.24, depth: 0.95, color: UIColor(rgb: 0x39434D), x: 0.72, y: 1.28, z: 0.55, parent: root)
            _ = addSphere(radius: 0.14, color: UIColor(rgb: 0xFF5A5A), x: 0.72, y: 1.3, z: 1.05, parent: root, emissive: true)
            _ = addCone(topRadius: 0.03, bottomRadius: 0.18, height: 0.55, color: UIColor(rgb: 0xD5DCE3), x: -0.42, y: 2.62, z: 0, parent: root)
            _ = addCone(topRadius: 0.03, bottomRadius: 0.18, height: 0.55, color: UIColor(rgb: 0xD5DCE3), x: 0.42, y: 2.62, z: 0, parent: root)
        }
        return root
    }

    // MARK: Enemy lairs

    func makeEnemyVisual(brute: Bool) -> (SCNNode, SCNNode) {
        let root: SCNNode = SCNNode()
        let rust: UIColor = UIColor(rgb: 0x7A3B2E)
        let darkMetal: UIColor = UIColor(rgb: 0x3A3436)
        // Squat mech body on two stubby legs.
        _ = addBox(width: 0.42, height: 0.62, depth: 0.46, color: darkMetal, x: -0.32, y: 0.34, z: 0, parent: root)
        _ = addBox(width: 0.42, height: 0.62, depth: 0.46, color: darkMetal, x: 0.32, y: 0.34, z: 0, parent: root)
        _ = addBox(width: 1.25, height: 0.95, depth: 0.95, color: rust, x: 0, y: 1.08, z: 0, parent: root)
        _ = addBox(width: 1.32, height: 0.24, depth: 1.0, color: UIColor(rgb: 0x5C2A20), x: 0, y: 1.62, z: 0, parent: root)
        _ = addSphere(radius: 0.17, color: UIColor(rgb: 0xFF3B30), x: 0, y: 1.18, z: 0.52, parent: root, emissive: true)
        // Head with angry red eyes and horns (front is +Z).
        _ = addBox(width: 0.82, height: 0.66, depth: 0.72, color: darkMetal, x: 0, y: 2.02, z: 0, parent: root)
        _ = addBox(width: 0.16, height: 0.1, depth: 0.06, color: UIColor(rgb: 0xFF3B30), x: -0.2, y: 2.08, z: 0.38, parent: root, emissive: true)
        _ = addBox(width: 0.16, height: 0.1, depth: 0.06, color: UIColor(rgb: 0xFF3B30), x: 0.2, y: 2.08, z: 0.38, parent: root, emissive: true)
        _ = addBox(width: 0.42, height: 0.09, depth: 0.06, color: UIColor(rgb: 0xE8EDF1), x: 0, y: 1.82, z: 0.38, parent: root)
        let hornLeft: SCNNode = addCone(topRadius: 0.03, bottomRadius: 0.16, height: 0.62, color: UIColor(rgb: 0xD5DCE3), x: -0.45, y: 2.48, z: 0, parent: root)
        hornLeft.eulerAngles.z = 0.5
        let hornRight: SCNNode = addCone(topRadius: 0.03, bottomRadius: 0.16, height: 0.62, color: UIColor(rgb: 0xD5DCE3), x: 0.45, y: 2.48, z: 0, parent: root)
        hornRight.eulerAngles.z = -0.5
        // Claw arms.
        let armLeft: SCNNode = addBox(width: 0.3, height: 0.95, depth: 0.34, color: rust, x: -0.82, y: 1.05, z: 0.18, parent: root)
        armLeft.eulerAngles.x = -0.55
        let armRight: SCNNode = addBox(width: 0.3, height: 0.95, depth: 0.34, color: rust, x: 0.82, y: 1.05, z: 0.18, parent: root)
        armRight.eulerAngles.x = -0.55
        _ = addCone(topRadius: 0.03, bottomRadius: 0.14, height: 0.5, color: UIColor(rgb: 0xD5DCE3), x: -0.82, y: 0.62, z: 0.55, parent: root)
        _ = addCone(topRadius: 0.03, bottomRadius: 0.14, height: 0.5, color: UIColor(rgb: 0xD5DCE3), x: 0.82, y: 0.62, z: 0.55, parent: root)
        // Back spikes.
        for spikeIndex in 0..<3 {
            let spike: SCNNode = addCone(topRadius: 0.03, bottomRadius: 0.15, height: 0.55, color: UIColor(rgb: 0x8B9299), x: 0, y: 1.75, z: -0.35 + Float(spikeIndex) * 0.0, parent: root)
            spike.position.x = -0.35 + Float(spikeIndex) * 0.35
            spike.eulerAngles.x = -0.5
        }
        if brute {
            root.scale = SCNVector3(x: 1.45, y: 1.45, z: 1.45)
            _ = addBox(width: 1.45, height: 0.4, depth: 0.25, color: UIColor(rgb: 0x8A2F2B), x: 0, y: 1.35, z: 0.55, parent: root)
        }
        // Health bar (green part shrinks as it takes damage).
        _ = addBox(width: 1.25, height: 0.16, depth: 0.06, color: UIColor(rgb: 0x22282E), x: 0, y: 3.05, z: 0, parent: root)
        let healthBar: SCNNode = addBox(width: 1.18, height: 0.11, depth: 0.07, color: UIColor(rgb: 0x35C759), x: 0, y: 3.05, z: 0.02, parent: root, emissive: true, uniqueMaterial: true)
        return (root, healthBar)
    }

    func makeVillagerVisual(index: Int) -> SCNNode {
        let root: SCNNode = SCNNode()
        let outfits: [UIColor] = [
            UIColor(rgb: 0x3E7CB1), UIColor(rgb: 0xD94F70), UIColor(rgb: 0x7A9E43),
            UIColor(rgb: 0xE0A339), UIColor(rgb: 0x8A5FBF), UIColor(rgb: 0x3FA7A0)
        ]
        let hairs: [UIColor] = [
            UIColor(rgb: 0x2B2118), UIColor(rgb: 0x8A5A33), UIColor(rgb: 0xD9BE7E),
            UIColor(rgb: 0xA93226), UIColor(rgb: 0x39434D), UIColor(rgb: 0xE8E0D0)
        ]
        let outfit: UIColor = outfits[index % outfits.count]
        let hair: UIColor = hairs[index % hairs.count]
        let skin: UIColor = UIColor(rgb: 0xE8B48C)
        // Legs, dress/tunic body, arms.
        _ = addBox(width: 0.34, height: 0.72, depth: 0.38, color: UIColor(rgb: 0x5C4A3A), x: -0.22, y: 0.4, z: 0, parent: root)
        _ = addBox(width: 0.34, height: 0.72, depth: 0.38, color: UIColor(rgb: 0x5C4A3A), x: 0.22, y: 0.4, z: 0, parent: root)
        _ = addBox(width: 0.92, height: 1.0, depth: 0.54, color: outfit, x: 0, y: 1.28, z: 0, parent: root)
        _ = addBox(width: 0.96, height: 0.2, depth: 0.58, color: UIColor(rgb: 0xF2E3C9), x: 0, y: 0.86, z: 0, parent: root)
        let armLeft: SCNNode = addBox(width: 0.28, height: 0.82, depth: 0.32, color: outfit, x: -0.62, y: 1.3, z: 0, parent: root)
        armLeft.eulerAngles.z = 0.14
        let armRight: SCNNode = addBox(width: 0.28, height: 0.82, depth: 0.32, color: outfit, x: 0.62, y: 1.3, z: 0, parent: root)
        armRight.eulerAngles.z = -0.14
        _ = addSphere(radius: 0.15, color: skin, x: -0.68, y: 0.86, z: 0, parent: root)
        _ = addSphere(radius: 0.15, color: skin, x: 0.68, y: 0.86, z: 0, parent: root)
        // Head with hair, eyes, smile, cheeks. Front is +Z.
        _ = addBox(width: 0.72, height: 0.72, depth: 0.68, color: skin, x: 0, y: 2.18, z: 0, parent: root)
        _ = addBox(width: 0.78, height: 0.3, depth: 0.74, color: hair, x: 0, y: 2.52, z: -0.03, parent: root)
        _ = addBox(width: 0.78, height: 0.62, depth: 0.16, color: hair, x: 0, y: 2.24, z: -0.32, parent: root)
        _ = addBox(width: 0.13, height: 0.16, depth: 0.05, color: UIColor(rgb: 0x2B2118), x: -0.17, y: 2.22, z: 0.36, parent: root)
        _ = addBox(width: 0.13, height: 0.16, depth: 0.05, color: UIColor(rgb: 0x2B2118), x: 0.17, y: 2.22, z: 0.36, parent: root)
        _ = addBox(width: 0.28, height: 0.07, depth: 0.05, color: UIColor(rgb: 0x8A5A44), x: 0, y: 1.98, z: 0.36, parent: root)
        _ = addSphere(radius: 0.11, color: UIColor(rgb: 0xF2A0A0), x: -0.3, y: 2.05, z: 0.34, parent: root)
        _ = addSphere(radius: 0.11, color: UIColor(rgb: 0xF2A0A0), x: 0.3, y: 2.05, z: 0.34, parent: root)
        // Little quest marker bobbing above the head.
        let marker: SCNNode = addSphere(radius: 0.17, color: UIColor(rgb: 0xFFD166), x: 0, y: 3.12, z: 0, parent: root, emissive: true)
        marker.name = "questMarker"
        return root
    }

    func maybeSpawnLair(key: ChunkKey, centerX: Float, centerZ: Float, root: SCNNode, rng: inout SeedRNG) {
        let distanceFromSpawn: Float = sqrtf(centerX * centerX + centerZ * centerZ)
        if distanceFromSpawn < 55 { return }
        // Deterministic per chunk: about 1 chunk in 5 far from spawn.
        let lairRoll: Float = rng.nextFloat()
        if lairRoll > 0.2 { return }
        let localX: Float = rng.rangeFloat(-13, 13)
        let localZ: Float = rng.rangeFloat(-13, 13)
        let worldPosition: SCNVector3 = SCNVector3(x: centerX + localX, y: 0, z: centerZ + localZ)
        let lairID: String = "lair-\(seed)-\(key.x)-\(key.z)"
        if lairs[lairID] != nil { return }
        let isCleared: Bool = clearedLairs.contains(lairID)

        let lairRoot: SCNNode = SCNNode()
        lairRoot.position = SCNVector3(x: localX, y: 0, z: localZ)
        // Scorched ground ring and stone spikes.
        let ring: SCNNode = addCylinder(radius: 7.2, height: 0.07, color: isCleared ? UIColor(rgb: 0x7E8C7E) : UIColor(rgb: 0x4A3A34), x: 0, y: 0.04, z: 0, parent: lairRoot)
        ring.scale = SCNVector3(x: 1, y: 1, z: 0.92)
        for spikeIndex in 0..<9 {
            let angle: Float = Float(spikeIndex) / 9 * Float.pi * 2
            let spikeX: Float = sinf(angle) * 6.4
            let spikeZ: Float = cosf(angle) * 6.4
            let spikeHeight: Float = isCleared ? 1.1 : 2.3
            let spike: SCNNode = addCone(topRadius: 0.05, bottomRadius: 0.55, height: spikeHeight, color: UIColor(rgb: 0x5C5350), x: spikeX, y: spikeHeight / 2, z: spikeZ, parent: lairRoot)
            spike.eulerAngles.x = cosf(angle) * 0.22
            spike.eulerAngles.z = -sinf(angle) * 0.22
        }
        // Totem with a red banner (falls when cleared).
        _ = addCylinder(radius: 0.22, height: 4.4, color: UIColor(rgb: 0x4E3428), x: -4.6, y: 2.2, z: -3.8, parent: lairRoot)
        if !isCleared {
            _ = addBox(width: 1.5, height: 1.9, depth: 0.1, color: UIColor(rgb: 0xA93226), x: -3.75, y: 3.35, z: -3.8, parent: lairRoot)
            _ = addSphere(radius: 0.2, color: UIColor(rgb: 0xFF3B30), x: -4.6, y: 4.62, z: -3.8, parent: lairRoot, emissive: true)
        }
        // Bone-white rocks and glowing cracks.
        _ = addSphere(radius: 0.55, color: UIColor(rgb: 0xE8E0D0), x: 4.4, y: 0.3, z: 3.4, parent: lairRoot)
        _ = addSphere(radius: 0.4, color: UIColor(rgb: 0xE8E0D0), x: 5.1, y: 0.24, z: 2.6, parent: lairRoot)
        if !isCleared {
            _ = addBox(width: 2.6, height: 0.08, depth: 0.32, color: UIColor(rgb: 0xFF7A3D), x: 2.6, y: 0.1, z: -2.8, parent: lairRoot, emissive: true)
            _ = addBox(width: 1.8, height: 0.08, depth: 0.28, color: UIColor(rgb: 0xFF7A3D), x: -2.9, y: 0.1, z: 2.4, parent: lairRoot, emissive: true)
        }
        root.addChildNode(lairRoot)
        let lair: Lair = Lair(id: lairID, position: worldPosition, chunk: key, cleared: isCleared, node: lairRoot)
        lairs[lairID] = lair

        // The guarded Rich Crystal Rock in the middle.
        let richID: String = "\(lairID)-rich"
        var richAmount: Int = NodeKind.richCrystal.startingAmount
        if let savedAmount = remainingResources[richID] {
            richAmount = savedAmount
        }
        if richAmount > 0 {
            var richRNG: SeedRNG = SeedRNG(seed: chunkSeed(worldSeed: seed, chunkX: key.x * 7 + 1, chunkZ: key.z * 7 + 3))
            let richVisual: SCNNode = makeResourceVisual(kind: .richCrystal, rng: &richRNG)
            richVisual.position = SCNVector3(x: localX, y: 0, z: localZ)
            root.addChildNode(richVisual)
            let rich: ResourceNode = ResourceNode(id: richID, kind: .richCrystal, amount: richAmount, position: worldPosition, node: richVisual, chunk: key, baseScale: 1)
            resources[richID] = rich
        }

        if isCleared { return }
        // Colony: 3-5 guards, the last one is a brute.
        var guardCount: Int = 3 + rng.nextInt(3)
        if let savedCount = lairEnemyCounts[lairID] {
            guardCount = savedCount
        }
        if guardCount <= 0 { return }
        lairEnemyCounts[lairID] = guardCount
        for guardIndex in 0..<guardCount {
            let isBrute: Bool = guardIndex == guardCount - 1 && guardCount >= 4
            let angle: Float = Float(guardIndex) / Float(max(guardCount, 1)) * Float.pi * 2 + rng.rangeFloat(-0.4, 0.4)
            let guardRadius: Float = rng.rangeFloat(3.4, 5.2)
            let guardPosition: SCNVector3 = SCNVector3(x: worldPosition.x + sinf(angle) * guardRadius, y: 0, z: worldPosition.z + cosf(angle) * guardRadius)
            let visual: (SCNNode, SCNNode) = makeEnemyVisual(brute: isBrute)
            visual.0.position = guardPosition
            scene.rootNode.addChildNode(visual.0)
            let health: Float = isBrute ? 220 : 85
            let enemy: Enemy = Enemy(id: "\(lairID)-guard\(guardIndex)", lairID: lairID, position: guardPosition, home: worldPosition, health: health, node: visual.0, healthBar: visual.1)
            enemy.patrolPhase = rng.rangeFloat(0, Float.pi * 2)
            enemies.append(enemy)
        }
    }
}
