import Foundation
import SceneKit
import UIKit

// Chunk generation, split from GameWorld.swift for Swift Playground build speed.

extension GameModel {

    // MARK: Chunks (endless seeded world)

    func chunkKey(for position: SCNVector3) -> ChunkKey {
        // Chunk (0,0) is centred on the Core and covers -22...22.
        let x: Int = Int(floorf((position.x + chunkSize / 2) / chunkSize))
        let z: Int = Int(floorf((position.z + chunkSize / 2) / chunkSize))
        return ChunkKey(x: x, z: z)
    }

    func loadInitialChunks() {
        chunks = [:]
        resources = [:]
        chunkQueue = []
        let center: ChunkKey = chunkKey(for: playerPosition)
        var keys: [ChunkKey] = []
        for dx in -chunkRadius...chunkRadius {
            for dz in -chunkRadius...chunkRadius {
                keys.append(ChunkKey(x: center.x + dx, z: center.z + dz))
            }
        }
        // Load the closest chunks first, the rest stream in during play.
        keys.sort { a, b in
            let da: Int = abs(a.x - center.x) + abs(a.z - center.z)
            let db: Int = abs(b.x - center.x) + abs(b.z - center.z)
            return da < db
        }
        var loaded: Int = 0
        for key in keys {
            if loaded < 5 {
                loadChunk(key)
                loaded += 1
            } else {
                chunkQueue.append(key)
            }
        }
    }

    func clearChunks() {
        for node in chunks.values {
            node.removeFromParentNode()
        }
        for enemy in enemies {
            enemy.node.removeFromParentNode()
        }
        enemies = []
        lairs = [:]
        chunks = [:]
        resources = [:]
        chunkQueue = []
    }

    func updateChunks() {
        let center: ChunkKey = chunkKey(for: playerPosition)
        var desired: [ChunkKey] = []
        for dx in -chunkRadius...chunkRadius {
            for dz in -chunkRadius...chunkRadius {
                desired.append(ChunkKey(x: center.x + dx, z: center.z + dz))
            }
        }
        // Unload far chunks, remembering what is left in each resource.
        var toRemove: [ChunkKey] = []
        for key in chunks.keys {
            if abs(key.x - center.x) > chunkRadius || abs(key.z - center.z) > chunkRadius {
                toRemove.append(key)
            }
        }
        for key in toRemove {
            unloadChunk(key)
        }
        // Queue missing chunks, nearest first.
        chunkQueue = []
        for key in desired {
            if chunks[key] == nil {
                chunkQueue.append(key)
            }
        }
        chunkQueue.sort { a, b in
            let da: Int = abs(a.x - center.x) + abs(a.z - center.z)
            let db: Int = abs(b.x - center.x) + abs(b.z - center.z)
            return da < db
        }
        if let next = chunkQueue.first {
            loadChunk(next)
            chunkQueue.removeFirst()
        }
    }

    func unloadChunk(_ key: ChunkKey) {
        var ids: [String] = []
        for resource in resources.values {
            if resource.chunk == key {
                if resource.amount == resource.kind.startingAmount {
                    remainingResources.removeValue(forKey: resource.id)
                } else {
                    remainingResources[resource.id] = resource.amount
                }
                ids.append(resource.id)
            }
        }
        for id in ids {
            resources.removeValue(forKey: id)
        }
        var remainingEnemies: [Enemy] = []
        for enemy in enemies {
            if let lair = lairs[enemy.lairID], lair.chunk == key {
                enemy.node.removeFromParentNode()
            } else {
                remainingEnemies.append(enemy)
            }
        }
        enemies = remainingEnemies
        var lairIDs: [String] = []
        for lair in lairs.values {
            if lair.chunk == key {
                lairIDs.append(lair.id)
            }
        }
        for id in lairIDs {
            lairs.removeValue(forKey: id)
        }
        if let node = chunks[key] {
            node.removeFromParentNode()
        }
        chunks.removeValue(forKey: key)
    }

    func loadChunk(_ key: ChunkKey) {
        if chunks[key] != nil { return }
        var rng: SeedRNG = SeedRNG(seed: chunkSeed(worldSeed: seed, chunkX: key.x, chunkZ: key.z))
        let root: SCNNode = SCNNode()
        let centerX: Float = Float(key.x) * chunkSize
        let centerZ: Float = Float(key.z) * chunkSize
        root.position = SCNVector3(x: centerX, y: 0, z: centerZ)

        // Biome is decided by the seed, so the same seed always matches.
        let biomeRoll: Float = rng.nextFloat()
        var groundColor: UIColor = UIColor(rgb: 0x69A85A)
        var biome: Int = 0 // 0 meadow, 1 forest, 2 desert, 3 rocky
        if biomeRoll < 0.38 {
            biome = 1
            groundColor = UIColor(rgb: 0x558F4E)
        } else if biomeRoll < 0.58 {
            biome = 0
            groundColor = UIColor(rgb: 0x74B45F)
        } else if biomeRoll < 0.79 {
            biome = 2
            groundColor = UIColor(rgb: 0xD9BE7E)
        } else {
            biome = 3
            groundColor = UIColor(rgb: 0x8E9A8B)
        }
        if key.x == 0 && key.z == 0 {
            biome = 1
            groundColor = UIColor(rgb: 0x63A856)
        }

        let groundGeometry: SCNPlane = SCNPlane(width: CGFloat(chunkSize), height: CGFloat(chunkSize))
        groundGeometry.materials = [makeMaterial(color: groundColor)]
        let ground: SCNNode = SCNNode(geometry: groundGeometry)
        ground.eulerAngles.x = -Float.pi / 2
        ground.position = SCNVector3(x: 0, y: -0.02, z: 0)
        ground.castsShadow = false
        root.addChildNode(ground)

        // Soft colour patches so the ground does not look flat.
        for _ in 0..<6 {
            let patchX: Float = rng.rangeFloat(-chunkSize / 2 + 4, chunkSize / 2 - 4)
            let patchZ: Float = rng.rangeFloat(-chunkSize / 2 + 4, chunkSize / 2 - 4)
            let patchRadius: Float = rng.rangeFloat(2.5, 5.5)
            let patch: SCNNode = addCylinder(radius: patchRadius, height: 0.04, color: patchColor(biome: biome, rng: &rng), x: patchX, y: 0.01, z: patchZ, parent: root)
            patch.scale = SCNVector3(x: 1, y: 1, z: rng.rangeFloat(0.55, 0.9))
        }

        // Dirt clearing around the Core so the base area reads as home.
        if key.x == 0 && key.z == 0 {
            let clearing: SCNNode = addCylinder(radius: 6.5, height: 0.05, color: UIColor(rgb: 0xB99B6B), x: 0, y: 0.02, z: 0, parent: root)
            clearing.scale = SCNVector3(x: 1, y: 1, z: 0.92)
            let path: SCNNode = addBox(width: 2.4, height: 0.05, depth: 15, color: UIColor(rgb: 0xC7AB7C), x: 0, y: 0.02, z: 12, parent: root)
            path.eulerAngles.y = 0.06
        }

        // Ponds with reeds in green biomes.
        if (biome == 0 || biome == 1) && rng.chance(0.32) && !(key.x == 0 && key.z == 0) {
            let pondX: Float = rng.rangeFloat(-13, 13)
            let pondZ: Float = rng.rangeFloat(-13, 13)
            let pond: SCNNode = addCylinder(radius: rng.rangeFloat(3.2, 4.6), height: 0.09, color: UIColor(rgb: 0x4FA8D8), x: pondX, y: 0.05, z: pondZ, parent: root, emissive: true)
            pond.scale = SCNVector3(x: 1, y: 1, z: rng.rangeFloat(0.65, 0.9))
            for reedIndex in 0..<6 {
                let reedAngle: Float = Float(reedIndex) / 6 * Float.pi * 2
                let reedX: Float = pondX + sinf(reedAngle) * 3.6
                let reedZ: Float = pondZ + cosf(reedAngle) * 2.9
                _ = addCone(topRadius: 0.03, bottomRadius: 0.14, height: 1.15, color: UIColor(rgb: 0x3F7D3A), x: reedX, y: 0.55, z: reedZ, parent: root)
            }
            _ = addSphere(radius: 0.32, color: UIColor(rgb: 0x7FC96B), x: pondX + 1.1, y: 0.16, z: pondZ + 0.6, parent: root)
            _ = addSphere(radius: 0.16, color: UIColor(rgb: 0xFF9DE2), x: pondX + 1.1, y: 0.34, z: pondZ + 0.6, parent: root, emissive: true)
        }

        scene.rootNode.addChildNode(root)
        chunks[key] = root

        // Decide the resources for this chunk.
        let distanceFromSpawn: Float = sqrtf(centerX * centerX + centerZ * centerZ)
        var placements: [(NodeKind, Float, Float)] = []

        if key.x == 0 && key.z == 0 {
            // Guaranteed starter resources around the core.
            placements.append((.tree, -9, -6))
            placements.append((.tree, -12, 3))
            placements.append((.tree, 10, -9))
            placements.append((.tree, 13, 5))
            placements.append((.stone, 8, 10))
            placements.append((.stone, -8, 11))
            placements.append((.stone, 14, -3))
            placements.append((.iron, -15, -11))
            placements.append((.copper, 16, 12))
        }

        let extraCount: Int = rng.rangeInt(7, 10)
        var attempts: Int = 0
        var placedExtra: Int = 0
        while placedExtra < extraCount && attempts < 60 {
            attempts += 1
            let localX: Float = rng.rangeFloat(-chunkSize / 2 + 3, chunkSize / 2 - 3)
            let localZ: Float = rng.rangeFloat(-chunkSize / 2 + 3, chunkSize / 2 - 3)
            let worldX: Float = centerX + localX
            let worldZ: Float = centerZ + localZ
            if sqrtf(worldX * worldX + worldZ * worldZ) < 8 {
                continue
            }
            var tooClose: Bool = false
            for existing in placements {
                let dx: Float = existing.1 - localX
                let dz: Float = existing.2 - localZ
                if sqrtf(dx * dx + dz * dz) < 5 {
                    tooClose = true
                }
            }
            if tooClose { continue }
            let kind: NodeKind = pickNodeKind(biome: biome, distance: distanceFromSpawn, rng: &rng)
            placements.append((kind, localX, localZ))
            placedExtra += 1
        }

        var index: Int = 0
        for placement in placements {
            let worldPosition: SCNVector3 = SCNVector3(x: centerX + placement.1, y: 0, z: centerZ + placement.2)
            let id: String = "\(seed)-\(key.x)-\(key.z)-\(index)"
            index += 1
            var amount: Int = placement.0.startingAmount
            if let savedAmount = remainingResources[id] {
                amount = savedAmount
            }
            if amount <= 0 {
                continue
            }
            var overlapsBuilding: Bool = false
            for building in buildings {
                if distanceXZ(worldPosition, building.position) < 3.2 {
                    overlapsBuilding = true
                }
            }
            if overlapsBuilding { continue }

            // Independent RNG per resource: depleted/blocked nodes must
            // not shift how later resources (or the lair) generate.
            var visualRNG: SeedRNG = SeedRNG(seed: chunkSeed(worldSeed: seed &+ index &* 7919, chunkX: key.x, chunkZ: key.z))
            let scale: Float = visualRNG.rangeFloat(0.9, 1.25)
            let visual: SCNNode = makeResourceVisual(kind: placement.0, rng: &visualRNG)
            visual.position = SCNVector3(x: placement.1, y: 0, z: placement.2)
            visual.scale = SCNVector3(x: scale, y: scale, z: scale)
            visual.eulerAngles.y = visualRNG.rangeFloat(0, Float.pi * 2)
            root.addChildNode(visual)
            let resource: ResourceNode = ResourceNode(id: id, kind: placement.0, amount: amount, position: worldPosition, node: visual, chunk: key, baseScale: scale)
            resources[id] = resource
        }

        // Enemy colonies guard Rich Crystal Rocks far from spawn.
        var lairRNG: SeedRNG = SeedRNG(seed: chunkSeed(worldSeed: seed &+ 424243, chunkX: key.x, chunkZ: key.z))
        maybeSpawnLair(key: key, centerX: centerX, centerZ: centerZ, root: root, rng: &lairRNG)

        // Small decoration: grass tufts, flowers, pebbles.
        for _ in 0..<10 {
            let localX: Float = rng.rangeFloat(-chunkSize / 2 + 2, chunkSize / 2 - 2)
            let localZ: Float = rng.rangeFloat(-chunkSize / 2 + 2, chunkSize / 2 - 2)
            if biome == 2 && rng.chance(0.4) {
                // Desert cactus.
                _ = addCylinder(radius: 0.34, height: 1.9, color: UIColor(rgb: 0x3E8F5A), x: localX, y: 0.95, z: localZ, parent: root)
                _ = addCylinder(radius: 0.2, height: 0.85, color: UIColor(rgb: 0x3E8F5A), x: localX + 0.52, y: 1.25, z: localZ, parent: root)
                _ = addSphere(radius: 0.16, color: UIColor(rgb: 0xFF9DE2), x: localX, y: 2.0, z: localZ, parent: root, emissive: true)
            } else if biome == 1 && rng.chance(0.3) {
                // Forest mushroom.
                _ = addCylinder(radius: 0.2, height: 0.55, color: UIColor(rgb: 0xF2E3C9), x: localX, y: 0.28, z: localZ, parent: root)
                _ = addCone(topRadius: 0.08, bottomRadius: 0.62, height: 0.55, color: UIColor(rgb: 0xD94F4F), x: localX, y: 0.8, z: localZ, parent: root)
                _ = addSphere(radius: 0.09, color: UIColor(rgb: 0xFFFFFF), x: localX + 0.25, y: 0.95, z: localZ + 0.15, parent: root)
            } else if biome == 2 || biome == 3 {
                let pebble: SCNNode = addSphere(radius: rng.rangeFloat(0.22, 0.45), color: UIColor(rgb: 0x9AA0A3), x: localX, y: 0.12, z: localZ, parent: root)
                pebble.scale = SCNVector3(x: 1, y: 0.55, z: 1)
            } else if rng.chance(0.3) {
                // Bush with berries.
                let bush: SCNNode = addSphere(radius: rng.rangeFloat(0.55, 0.85), color: UIColor(rgb: 0x3E7D3A), x: localX, y: 0.45, z: localZ, parent: root)
                bush.scale = SCNVector3(x: 1.15, y: 0.75, z: 1.0)
                _ = addSphere(radius: 0.11, color: UIColor(rgb: 0xE4572E), x: localX + 0.4, y: 0.72, z: localZ + 0.3, parent: root, emissive: true)
                _ = addSphere(radius: 0.11, color: UIColor(rgb: 0xE4572E), x: localX - 0.35, y: 0.6, z: localZ - 0.25, parent: root, emissive: true)
            } else {
                // Grass tuft with a flower.
                _ = addCone(topRadius: 0.02, bottomRadius: 0.32, height: 0.75, color: UIColor(rgb: 0x3F7D3A), x: localX, y: 0.36, z: localZ, parent: root)
                _ = addCone(topRadius: 0.02, bottomRadius: 0.22, height: 0.55, color: UIColor(rgb: 0x4C9141), x: localX + 0.3, y: 0.27, z: localZ - 0.2, parent: root)
                if rng.chance(0.55) {
                    let flowerColors: [UIColor] = [UIColor(rgb: 0xFFD166), UIColor(rgb: 0xFF9DE2), UIColor(rgb: 0xFFFFFF), UIColor(rgb: 0xC77DFF)]
                    let flower: UIColor = flowerColors[rng.rangeInt(0, 3)]
                    _ = addCylinder(radius: 0.035, height: 0.5, color: UIColor(rgb: 0x3F7D3A), x: localX + 0.35, y: 0.25, z: localZ + 0.2, parent: root)
                    _ = addSphere(radius: 0.15, color: flower, x: localX + 0.35, y: 0.55, z: localZ + 0.2, parent: root, emissive: true)
                }
            }
        }
    }

    func patchColor(biome: Int, rng: inout SeedRNG) -> UIColor {
        let roll: Float = rng.nextFloat()
        switch biome {
        case 1:
            return roll < 0.5 ? UIColor(rgb: 0x4C8347) : UIColor(rgb: 0x639C55)
        case 2:
            return roll < 0.5 ? UIColor(rgb: 0xCDB06F) : UIColor(rgb: 0xE6CC8F)
        case 3:
            return roll < 0.5 ? UIColor(rgb: 0x7E8C7E) : UIColor(rgb: 0x9DAB97)
        default:
            return roll < 0.5 ? UIColor(rgb: 0x67A855) : UIColor(rgb: 0x82C06B)
        }
    }

    func pickNodeKind(biome: Int, distance: Float, rng: inout SeedRNG) -> NodeKind {
        let roll: Float = rng.nextFloat()
        // Crystal only appears far from spawn, and gets commoner further out.
        if distance > 75 {
            let crystalChance: Float = min(0.22, 0.06 + distance / 900)
            if roll < crystalChance {
                return .crystal
            }
        }
        switch biome {
        case 1: // forest
            if roll < 0.62 { return .tree }
            if roll < 0.82 { return .stone }
            if roll < 0.92 { return .iron }
            return .copper
        case 2: // desert
            if roll < 0.16 { return .tree }
            if roll < 0.52 { return .stone }
            if roll < 0.74 { return .copper }
            return .iron
        case 3: // rocky
            if roll < 0.14 { return .tree }
            if roll < 0.55 { return .stone }
            if roll < 0.82 { return .iron }
            return .copper
        default: // meadow
            if roll < 0.45 { return .tree }
            if roll < 0.72 { return .stone }
            if roll < 0.88 { return .iron }
            return .copper
        }
    }

    // MARK: Resource visuals

    func makeResourceVisual(kind: NodeKind, rng: inout SeedRNG) -> SCNNode {
        let root: SCNNode = SCNNode()
        switch kind {
        case .tree:
            makeTreeVisual(parent: root, rng: &rng)
        case .stone:
            addRockCluster(parent: root, baseColor: UIColor(rgb: 0x8B9299), fleckColor: UIColor(rgb: 0xA7AFB6), rng: &rng)
        case .iron:
            addRockCluster(parent: root, baseColor: UIColor(rgb: 0x6E6259), fleckColor: UIColor(rgb: 0xC46A3B), rng: &rng)
        case .copper:
            addRockCluster(parent: root, baseColor: UIColor(rgb: 0x77665C), fleckColor: UIColor(rgb: 0x3FA7A0), rng: &rng)
        case .richCrystal:
            let richBase: SCNNode = addSphere(radius: 1.35, color: UIColor(rgb: 0x4E4458), x: 0, y: 0.55, z: 0, parent: root)
            richBase.scale = SCNVector3(x: 1.2, y: 0.75, z: 1.05)
            let richMain: SCNNode = addCone(topRadius: 0.04, bottomRadius: 0.72, height: 3.4, color: UIColor(rgb: 0xC77DFF), x: 0, y: 2.2, z: 0, parent: root, emissive: true)
            richMain.eulerAngles.z = 0.08
            let richSide: SCNNode = addCone(topRadius: 0.04, bottomRadius: 0.5, height: 2.3, color: UIColor(rgb: 0x63E6BE), x: 0.95, y: 1.55, z: 0.35, parent: root, emissive: true)
            richSide.eulerAngles.z = -0.4
            let richSideTwo: SCNNode = addCone(topRadius: 0.04, bottomRadius: 0.42, height: 1.8, color: UIColor(rgb: 0xFFD166), x: -0.9, y: 1.3, z: -0.3, parent: root, emissive: true)
            richSideTwo.eulerAngles.z = 0.45
            _ = addSphere(radius: 0.22, color: UIColor(rgb: 0xFFFFFF), x: 0.35, y: 2.9, z: 0.45, parent: root, emissive: true)
        case .crystal:
            _ = addSphere(radius: 0.85, color: UIColor(rgb: 0x6E6259), x: 0, y: 0.3, z: 0, parent: root)
            let main: SCNNode = addCone(topRadius: 0.03, bottomRadius: 0.48, height: 2.3, color: UIColor(rgb: 0xB07FE8), x: 0, y: 1.45, z: 0, parent: root, emissive: true)
            main.eulerAngles.z = 0.1
            let side: SCNNode = addCone(topRadius: 0.03, bottomRadius: 0.34, height: 1.55, color: UIColor(rgb: 0x8FD8F2), x: 0.62, y: 1.0, z: 0.25, parent: root, emissive: true)
            side.eulerAngles.z = -0.38
            let sideTwo: SCNNode = addCone(topRadius: 0.03, bottomRadius: 0.28, height: 1.2, color: UIColor(rgb: 0xD7A6F5), x: -0.58, y: 0.85, z: -0.2, parent: root, emissive: true)
            sideTwo.eulerAngles.z = 0.42
        }
        return root
    }

    // Pine, oak, birch and rare blossom trees, picked by the seed.
    func makeTreeVisual(parent root: SCNNode, rng: inout SeedRNG) {
        let species: Float = rng.nextFloat()
        if species < 0.45 {
            // Pine: tapered trunk, roots, three layered cones.
            _ = addCone(topRadius: 0.22, bottomRadius: 0.42, height: 2.1, color: UIColor(rgb: 0x7A4E2A), x: 0, y: 1.05, z: 0, parent: root)
            for rootIndex in 0..<3 {
                let angle: Float = Float(rootIndex) / 3 * Float.pi * 2
                let rootPiece: SCNNode = addBox(width: 0.22, height: 0.18, depth: 0.85, color: UIColor(rgb: 0x6B4226), x: sinf(angle) * 0.45, y: 0.09, z: cosf(angle) * 0.45, parent: root)
                rootPiece.eulerAngles.y = angle
            }
            let greens: [UIColor] = [UIColor(rgb: 0x27693A), UIColor(rgb: 0x2F7A3E), UIColor(rgb: 0x3C8F47)]
            _ = addCone(topRadius: 0.35, bottomRadius: 1.75, height: 2.4, color: greens[0], x: 0, y: 2.9, z: 0, parent: root)
            _ = addCone(topRadius: 0.28, bottomRadius: 1.35, height: 2.1, color: greens[1], x: 0, y: 4.15, z: 0, parent: root)
            _ = addCone(topRadius: 0.05, bottomRadius: 0.9, height: 1.8, color: greens[2], x: 0, y: 5.35, z: 0, parent: root)
            if rng.chance(0.4) {
                _ = addSphere(radius: 0.16, color: UIColor(rgb: 0xE4572E), x: 0.85, y: 2.6, z: 0.5, parent: root, emissive: true)
                _ = addSphere(radius: 0.16, color: UIColor(rgb: 0xE4572E), x: -0.7, y: 3.5, z: -0.4, parent: root, emissive: true)
                _ = addSphere(radius: 0.16, color: UIColor(rgb: 0xFFD166), x: 0.3, y: 4.3, z: 0.75, parent: root, emissive: true)
            }
        } else if species < 0.78 {
            // Oak: thick trunk, angled branches, clustered round canopy.
            _ = addCone(topRadius: 0.34, bottomRadius: 0.55, height: 2.6, color: UIColor(rgb: 0x6B4226), x: 0, y: 1.3, z: 0, parent: root)
            let branchOne: SCNNode = addCylinder(radius: 0.17, height: 1.7, color: UIColor(rgb: 0x6B4226), x: 0.65, y: 2.9, z: 0.15, parent: root)
            branchOne.eulerAngles.z = -0.7
            let branchTwo: SCNNode = addCylinder(radius: 0.15, height: 1.5, color: UIColor(rgb: 0x6B4226), x: -0.6, y: 3.0, z: -0.2, parent: root)
            branchTwo.eulerAngles.z = 0.75
            let canopy: [UIColor] = [UIColor(rgb: 0x3C8F47), UIColor(rgb: 0x4CA653), UIColor(rgb: 0x357A40)]
            let main: SCNNode = addSphere(radius: 1.75, color: canopy[0], x: 0, y: 4.3, z: 0, parent: root)
            main.scale = SCNVector3(x: 1.1, y: 0.88, z: 1.05)
            _ = addSphere(radius: 1.15, color: canopy[1], x: 1.35, y: 3.7, z: 0.5, parent: root)
            _ = addSphere(radius: 1.05, color: canopy[2], x: -1.3, y: 3.85, z: -0.45, parent: root)
            _ = addSphere(radius: 0.95, color: canopy[1], x: 0.35, y: 5.25, z: -0.5, parent: root)
            if rng.chance(0.5) {
                _ = addSphere(radius: 0.17, color: UIColor(rgb: 0xE4572E), x: 1.5, y: 3.3, z: 0.9, parent: root, emissive: true)
                _ = addSphere(radius: 0.17, color: UIColor(rgb: 0xE4572E), x: -1.45, y: 3.5, z: 0.35, parent: root, emissive: true)
                _ = addSphere(radius: 0.17, color: UIColor(rgb: 0xE4572E), x: 0.2, y: 4.9, z: 1.35, parent: root, emissive: true)
            }
        } else if species < 0.93 {
            // Birch: white trunk with dark marks, light airy canopy.
            _ = addCylinder(radius: 0.26, height: 3.4, color: UIColor(rgb: 0xEDE6DA), x: 0, y: 1.7, z: 0, parent: root)
            for markIndex in 0..<4 {
                let markY: Float = 0.7 + Float(markIndex) * 0.75
                _ = addBox(width: 0.3, height: 0.11, depth: 0.06, color: UIColor(rgb: 0x3A3630), x: 0, y: markY, z: 0.25, parent: root)
            }
            _ = addSphere(radius: 1.35, color: UIColor(rgb: 0x6FBF5E), x: 0, y: 4.5, z: 0, parent: root)
            _ = addSphere(radius: 0.95, color: UIColor(rgb: 0x82CC6E), x: 0.95, y: 3.95, z: 0.4, parent: root)
            _ = addSphere(radius: 0.85, color: UIColor(rgb: 0x5DAE52), x: -0.9, y: 4.1, z: -0.35, parent: root)
        } else {
            // Rare blossom tree.
            _ = addCone(topRadius: 0.3, bottomRadius: 0.5, height: 2.5, color: UIColor(rgb: 0x5E3A28), x: 0, y: 1.25, z: 0, parent: root)
            _ = addSphere(radius: 1.65, color: UIColor(rgb: 0xF2A7C3), x: 0, y: 4.15, z: 0, parent: root)
            _ = addSphere(radius: 1.05, color: UIColor(rgb: 0xF7BCD2), x: 1.25, y: 3.6, z: 0.45, parent: root)
            _ = addSphere(radius: 0.95, color: UIColor(rgb: 0xEE92B4), x: -1.2, y: 3.75, z: -0.4, parent: root)
            _ = addSphere(radius: 0.14, color: UIColor(rgb: 0xFFFFFF), x: 0.7, y: 4.8, z: 0.8, parent: root, emissive: true)
            _ = addSphere(radius: 0.14, color: UIColor(rgb: 0xFFFFFF), x: -0.8, y: 4.5, z: 0.6, parent: root, emissive: true)
        }
        // Little bush at the base of every tree.
        let baseBush: SCNNode = addSphere(radius: 0.5, color: UIColor(rgb: 0x3E7D3A), x: 0.75, y: 0.32, z: 0.55, parent: root)
        baseBush.scale = SCNVector3(x: 1.15, y: 0.7, z: 1.0)
    }

    func addRockCluster(parent: SCNNode, baseColor: UIColor, fleckColor: UIColor, rng: inout SeedRNG) {
        let main: SCNNode = addSphere(radius: 1.0, color: baseColor, x: 0, y: 0.62, z: 0, parent: parent)
        main.scale = SCNVector3(x: 1.15, y: 0.78, z: 1.0)
        let side: SCNNode = addSphere(radius: 0.66, color: baseColor, x: 0.85, y: 0.42, z: 0.35, parent: parent)
        side.scale = SCNVector3(x: 1.0, y: 0.72, z: 0.9)
        let back: SCNNode = addSphere(radius: 0.55, color: baseColor, x: -0.75, y: 0.36, z: -0.4, parent: parent)
        back.scale = SCNVector3(x: 1.0, y: 0.7, z: 1.0)
        for _ in 0..<9 {
            let fleckX: Float = rng.rangeFloat(-0.8, 0.9)
            let fleckY: Float = rng.rangeFloat(0.55, 1.15)
            let fleckZ: Float = rng.rangeFloat(0.45, 0.85)
            _ = addBox(width: 0.24, height: 0.18, depth: 0.14, color: fleckColor, x: fleckX, y: fleckY, z: fleckZ, parent: parent, emissive: true)
        }
    }
}
