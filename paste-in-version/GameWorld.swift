import Foundation
import SceneKit
import UIKit

extension GameModel {

    // MARK: Scene setup

    func setupScene() {
        scene.background.contents = UIColor(rgb: 0x87BFE0)
        scene.fogColor = UIColor(rgb: 0xA8CCE4)
        scene.fogStartDistance = 60
        scene.fogEndDistance = 135
        scene.fogDensityExponent = 1

        cameraNode = SCNNode()
        let camera: SCNCamera = SCNCamera()
        camera.fieldOfView = 55
        camera.zNear = 0.1
        camera.zFar = 260
        cameraNode.camera = camera
        scene.rootNode.addChildNode(cameraNode)

        sunNode = SCNNode()
        let sun: SCNLight = SCNLight()
        sun.type = .directional
        sun.intensity = 1000
        sun.color = UIColor(rgb: 0xFFF2D8)
        sun.castsShadow = true
        sun.shadowRadius = 4
        sunNode.light = sun
        sunNode.position = SCNVector3(x: 35, y: 55, z: 20)
        sunNode.look(at: SCNVector3(x: 0, y: 0, z: 0), up: SCNVector3(x: 0, y: 1, z: 0), localFront: SCNVector3(x: 0, y: 0, z: -1))
        scene.rootNode.addChildNode(sunNode)

        let ambientNode: SCNNode = SCNNode()
        let ambient: SCNLight = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 430
        ambient.color = UIColor(rgb: 0xDCEFFF)
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        makeCore()
        makePlayer()
    }

    func makeCore() {
        let core: SCNNode = SCNNode()
        core.position = corePosition
        _ = addCylinder(radius: 2.3, height: 0.5, color: UIColor(rgb: 0x5B6670), x: 0, y: 0.25, z: 0, parent: core)
        _ = addCylinder(radius: 1.55, height: 1.5, color: UIColor(rgb: 0x39434D), x: 0, y: 1.15, z: 0, parent: core)
        _ = addBox(width: 2.2, height: 0.35, depth: 2.2, color: UIColor(rgb: 0x2E9E6B), x: 0, y: 2.05, z: 0, parent: core)
        let crystal: SCNNode = addCone(topRadius: 0.05, bottomRadius: 0.65, height: 1.9, color: UIColor(rgb: 0x63E6BE), x: 0, y: 3.25, z: 0, parent: core, emissive: true)
        crystal.name = "coreCrystal"
        coreCrystal = crystal
        // Four little lights around the core.
        let offsets: [(Float, Float)] = [(2.0, 2.0), (-2.0, 2.0), (2.0, -2.0), (-2.0, -2.0)]
        for offset in offsets {
            _ = addSphere(radius: 0.18, color: UIColor(rgb: 0xFFE08A), x: offset.0, y: 0.55, z: offset.1, parent: core, emissive: true)
        }
        scene.rootNode.addChildNode(core)
    }

    func makePlayer() {
        playerNode = SCNNode()
        playerNode.position = playerPosition
        playerNode.eulerAngles.y = playerHeading

        let skin: UIColor = UIColor(rgb: 0xE8B48C)
        let jacket: UIColor = UIColor(rgb: 0xE07B39)
        let jacketDark: UIColor = UIColor(rgb: 0xB95E27)
        let pants: UIColor = UIColor(rgb: 0x33526B)
        let boots: UIColor = UIColor(rgb: 0x2B2118)

        // Legs with hip pivots so they swing while walking.
        let leftLeg: SCNNode = SCNNode()
        leftLeg.position = SCNVector3(x: -0.24, y: 0.92, z: 0)
        _ = addBox(width: 0.36, height: 0.78, depth: 0.4, color: pants, x: 0, y: -0.39, z: 0, parent: leftLeg)
        _ = addBox(width: 0.4, height: 0.2, depth: 0.64, color: boots, x: 0, y: -0.83, z: 0.09, parent: leftLeg)
        playerNode.addChildNode(leftLeg)
        playerLeftLeg = leftLeg

        let rightLeg: SCNNode = SCNNode()
        rightLeg.position = SCNVector3(x: 0.24, y: 0.92, z: 0)
        _ = addBox(width: 0.36, height: 0.78, depth: 0.4, color: pants, x: 0, y: -0.39, z: 0, parent: rightLeg)
        _ = addBox(width: 0.4, height: 0.2, depth: 0.64, color: boots, x: 0, y: -0.83, z: 0.09, parent: rightLeg)
        playerNode.addChildNode(rightLeg)
        playerRightLeg = rightLeg

        // Torso: jacket, zipper, pockets, belt with buckle.
        _ = addBox(width: 0.98, height: 1.02, depth: 0.56, color: jacket, x: 0, y: 1.42, z: 0, parent: playerNode)
        _ = addBox(width: 0.14, height: 0.98, depth: 0.06, color: jacketDark, x: 0, y: 1.42, z: 0.3, parent: playerNode)
        _ = addBox(width: 0.3, height: 0.3, depth: 0.07, color: jacketDark, x: -0.3, y: 1.2, z: 0.3, parent: playerNode)
        _ = addBox(width: 0.3, height: 0.3, depth: 0.07, color: jacketDark, x: 0.3, y: 1.2, z: 0.3, parent: playerNode)
        _ = addBox(width: 1.02, height: 0.2, depth: 0.6, color: UIColor(rgb: 0x39434D), x: 0, y: 0.94, z: 0, parent: playerNode)
        _ = addBox(width: 0.24, height: 0.16, depth: 0.07, color: UIColor(rgb: 0xFFD166), x: 0, y: 0.94, z: 0.32, parent: playerNode, emissive: true)
        _ = addBox(width: 0.7, height: 0.22, depth: 0.58, color: UIColor(rgb: 0xF2E3C9), x: 0, y: 1.98, z: 0, parent: playerNode)

        // Backpack with tanks, straps and a glowing core light.
        _ = addBox(width: 0.82, height: 1.0, depth: 0.36, color: UIColor(rgb: 0x2E9E6B), x: 0, y: 1.48, z: -0.48, parent: playerNode)
        _ = addBox(width: 0.86, height: 0.24, depth: 0.4, color: UIColor(rgb: 0x257A52), x: 0, y: 2.02, z: -0.48, parent: playerNode)
        _ = addCylinder(radius: 0.15, height: 0.78, color: UIColor(rgb: 0xB9C2CC), x: -0.26, y: 1.5, z: -0.72, parent: playerNode)
        _ = addCylinder(radius: 0.15, height: 0.78, color: UIColor(rgb: 0xB9C2CC), x: 0.26, y: 1.5, z: -0.72, parent: playerNode)
        _ = addSphere(radius: 0.14, color: UIColor(rgb: 0x63E6BE), x: 0, y: 1.72, z: -0.7, parent: playerNode, emissive: true)
        _ = addBox(width: 0.16, height: 0.9, depth: 0.08, color: UIColor(rgb: 0x257A52), x: -0.34, y: 1.5, z: 0.3, parent: playerNode)
        _ = addBox(width: 0.16, height: 0.9, depth: 0.08, color: UIColor(rgb: 0x257A52), x: 0.34, y: 1.5, z: 0.3, parent: playerNode)

        // Arms with shoulder pivots; right arm holds the tool.
        let leftArm: SCNNode = SCNNode()
        leftArm.position = SCNVector3(x: -0.64, y: 1.84, z: 0)
        _ = addBox(width: 0.32, height: 0.72, depth: 0.36, color: jacket, x: 0, y: -0.36, z: 0, parent: leftArm)
        _ = addBox(width: 0.3, height: 0.3, depth: 0.34, color: skin, x: 0, y: -0.86, z: 0, parent: leftArm)
        playerNode.addChildNode(leftArm)
        playerLeftArm = leftArm

        let rightArm: SCNNode = SCNNode()
        rightArm.position = SCNVector3(x: 0.64, y: 1.84, z: 0)
        _ = addBox(width: 0.32, height: 0.72, depth: 0.36, color: jacket, x: 0, y: -0.36, z: 0, parent: rightArm)
        _ = addBox(width: 0.3, height: 0.3, depth: 0.34, color: skin, x: 0, y: -0.86, z: 0.02, parent: rightArm)
        let toolHandle: SCNNode = addBox(width: 0.11, height: 0.85, depth: 0.11, color: UIColor(rgb: 0x8A5A33), x: 0, y: -1.05, z: 0.24, parent: rightArm)
        toolHandle.eulerAngles.x = 0.35
        let toolHead: SCNNode = addBox(width: 0.62, height: 0.17, depth: 0.17, color: UIColor(rgb: 0xC7CDD4), x: 0, y: -1.42, z: 0.38, parent: rightArm)
        toolHead.eulerAngles.z = 0.18
        _ = addBox(width: 0.18, height: 0.3, depth: 0.16, color: UIColor(rgb: 0x9AA5B1), x: -0.36, y: -1.52, z: 0.38, parent: rightArm)
        playerArm = rightArm
        playerNode.addChildNode(rightArm)

        // Blocky head: hair, cap, eyes, nose, smile, ears. Front is +Z.
        let head: SCNNode = SCNNode()
        head.position = SCNVector3(x: 0, y: 2.42, z: 0)
        _ = addBox(width: 0.78, height: 0.78, depth: 0.74, color: skin, x: 0, y: 0, z: 0, parent: head)
        _ = addBox(width: 0.84, height: 0.3, depth: 0.8, color: UIColor(rgb: 0x4A3220), x: 0, y: 0.34, z: -0.03, parent: head)
        _ = addBox(width: 0.84, height: 0.55, depth: 0.18, color: UIColor(rgb: 0x4A3220), x: 0, y: 0.12, z: -0.34, parent: head)
        _ = addBox(width: 0.86, height: 0.18, depth: 0.82, color: UIColor(rgb: 0x2E9E6B), x: 0, y: 0.52, z: 0, parent: head)
        _ = addBox(width: 0.74, height: 0.09, depth: 0.44, color: UIColor(rgb: 0x257A52), x: 0, y: 0.44, z: 0.55, parent: head)
        _ = addBox(width: 0.15, height: 0.15, depth: 0.05, color: UIColor(rgb: 0xFFFFFF), x: -0.19, y: 0.06, z: 0.39, parent: head)
        _ = addBox(width: 0.15, height: 0.15, depth: 0.05, color: UIColor(rgb: 0xFFFFFF), x: 0.19, y: 0.06, z: 0.39, parent: head)
        _ = addBox(width: 0.08, height: 0.11, depth: 0.05, color: UIColor(rgb: 0x2B4A6B), x: -0.19, y: 0.05, z: 0.42, parent: head)
        _ = addBox(width: 0.08, height: 0.11, depth: 0.05, color: UIColor(rgb: 0x2B4A6B), x: 0.19, y: 0.05, z: 0.42, parent: head)
        _ = addBox(width: 0.14, height: 0.2, depth: 0.1, color: UIColor(rgb: 0xD69A6B), x: 0, y: -0.1, z: 0.4, parent: head)
        _ = addBox(width: 0.34, height: 0.07, depth: 0.05, color: UIColor(rgb: 0x8A5A44), x: 0, y: -0.27, z: 0.39, parent: head)
        _ = addBox(width: 0.1, height: 0.24, depth: 0.2, color: skin, x: -0.44, y: 0, z: 0, parent: head)
        _ = addBox(width: 0.1, height: 0.24, depth: 0.2, color: skin, x: 0.44, y: 0, z: 0, parent: head)
        playerNode.addChildNode(head)
        playerHead = head

        scene.rootNode.addChildNode(playerNode)
    }


    // MARK: Shape helpers

    func makeMaterial(color: UIColor, emissive: Bool = false) -> SCNMaterial {
        let material: SCNMaterial = SCNMaterial()
        material.diffuse.contents = color
        material.specular.contents = UIColor(white: 0.25, alpha: 1.0)
        material.shininess = 0.25
        if emissive {
            material.emission.contents = color
            material.emission.intensity = 0.75
        }
        return material
    }

    @discardableResult
    func addBox(width: Float, height: Float, depth: Float, color: UIColor, x: Float, y: Float, z: Float, parent: SCNNode, emissive: Bool = false) -> SCNNode {
        let geometry: SCNBox = SCNBox(width: CGFloat(width), height: CGFloat(height), length: CGFloat(depth), chamferRadius: CGFloat(min(width, min(height, depth)) * 0.06))
        geometry.materials = [makeMaterial(color: color, emissive: emissive)]
        let node: SCNNode = SCNNode(geometry: geometry)
        node.position = SCNVector3(x: x, y: y, z: z)
        parent.addChildNode(node)
        return node
    }

    @discardableResult
    func addCylinder(radius: Float, height: Float, color: UIColor, x: Float, y: Float, z: Float, parent: SCNNode, emissive: Bool = false) -> SCNNode {
        let geometry: SCNCylinder = SCNCylinder(radius: CGFloat(radius), height: CGFloat(height))
        geometry.materials = [makeMaterial(color: color, emissive: emissive)]
        let node: SCNNode = SCNNode(geometry: geometry)
        node.position = SCNVector3(x: x, y: y, z: z)
        parent.addChildNode(node)
        return node
    }

    @discardableResult
    func addSphere(radius: Float, color: UIColor, x: Float, y: Float, z: Float, parent: SCNNode, emissive: Bool = false) -> SCNNode {
        let geometry: SCNSphere = SCNSphere(radius: CGFloat(radius))
        geometry.segmentCount = 14
        geometry.materials = [makeMaterial(color: color, emissive: emissive)]
        let node: SCNNode = SCNNode(geometry: geometry)
        node.position = SCNVector3(x: x, y: y, z: z)
        parent.addChildNode(node)
        return node
    }

    @discardableResult
    func addCone(topRadius: Float, bottomRadius: Float, height: Float, color: UIColor, x: Float, y: Float, z: Float, parent: SCNNode, emissive: Bool = false) -> SCNNode {
        let geometry: SCNCone = SCNCone(topRadius: CGFloat(topRadius), bottomRadius: CGFloat(bottomRadius), height: CGFloat(height))
        geometry.materials = [makeMaterial(color: color, emissive: emissive)]
        let node: SCNNode = SCNNode(geometry: geometry)
        node.position = SCNVector3(x: x, y: y, z: z)
        parent.addChildNode(node)
        return node
    }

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
            if loaded < 9 {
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
        root.addChildNode(ground)

        // Soft colour patches so the ground does not look flat.
        for _ in 0..<5 {
            let patchX: Float = rng.rangeFloat(-chunkSize / 2 + 4, chunkSize / 2 - 4)
            let patchZ: Float = rng.rangeFloat(-chunkSize / 2 + 4, chunkSize / 2 - 4)
            let patchRadius: Float = rng.rangeFloat(2.5, 5.5)
            let patch: SCNNode = addCylinder(radius: patchRadius, height: 0.04, color: patchColor(biome: biome, rng: &rng), x: patchX, y: 0.01, z: patchZ, parent: root)
            patch.scale = SCNVector3(x: 1, y: 1, z: rng.rangeFloat(0.55, 0.9))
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

            let scale: Float = rng.rangeFloat(0.9, 1.25)
            let visual: SCNNode = makeResourceVisual(kind: placement.0, rng: &rng)
            visual.position = SCNVector3(x: placement.1, y: 0, z: placement.2)
            visual.scale = SCNVector3(x: scale, y: scale, z: scale)
            visual.eulerAngles.y = rng.rangeFloat(0, Float.pi * 2)
            root.addChildNode(visual)
            let resource: ResourceNode = ResourceNode(id: id, kind: placement.0, amount: amount, position: worldPosition, node: visual, chunk: key, baseScale: scale)
            resources[id] = resource
        }

        // Enemy colonies guard Rich Crystal Rocks far from spawn.
        maybeSpawnLair(key: key, centerX: centerX, centerZ: centerZ, root: root, rng: &rng)

        // Small decoration: grass tufts, flowers, pebbles.
        for _ in 0..<7 {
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
            } else {
                _ = addCone(topRadius: 0.02, bottomRadius: 0.32, height: 0.75, color: UIColor(rgb: 0x3F7D3A), x: localX, y: 0.36, z: localZ, parent: root)
                if rng.chance(0.4) {
                    _ = addSphere(radius: 0.13, color: UIColor(rgb: 0xFFD166), x: localX + 0.35, y: 0.32, z: localZ + 0.2, parent: root, emissive: true)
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
            _ = addCylinder(radius: 0.34, height: 1.9, color: UIColor(rgb: 0x7A4E2A), x: 0, y: 0.95, z: 0, parent: root)
            let leafColor: UIColor = rng.chance(0.5) ? UIColor(rgb: 0x2F7A3E) : UIColor(rgb: 0x3C8F47)
            _ = addCone(topRadius: 0.15, bottomRadius: 1.55, height: 2.7, color: leafColor, x: 0, y: 3.0, z: 0, parent: root)
            _ = addCone(topRadius: 0.1, bottomRadius: 1.1, height: 2.1, color: leafColor, x: 0, y: 4.35, z: 0, parent: root)
            if rng.chance(0.45) {
                _ = addSphere(radius: 0.17, color: UIColor(rgb: 0xE4572E), x: 0.75, y: 2.65, z: 0.45, parent: root, emissive: true)
                _ = addSphere(radius: 0.17, color: UIColor(rgb: 0xE4572E), x: -0.65, y: 3.35, z: -0.35, parent: root, emissive: true)
            }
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

    func addRockCluster(parent: SCNNode, baseColor: UIColor, fleckColor: UIColor, rng: inout SeedRNG) {
        let main: SCNNode = addSphere(radius: 1.0, color: baseColor, x: 0, y: 0.62, z: 0, parent: parent)
        main.scale = SCNVector3(x: 1.15, y: 0.78, z: 1.0)
        let side: SCNNode = addSphere(radius: 0.66, color: baseColor, x: 0.85, y: 0.42, z: 0.35, parent: parent)
        side.scale = SCNVector3(x: 1.0, y: 0.72, z: 0.9)
        let back: SCNNode = addSphere(radius: 0.55, color: baseColor, x: -0.75, y: 0.36, z: -0.4, parent: parent)
        back.scale = SCNVector3(x: 1.0, y: 0.7, z: 1.0)
        for _ in 0..<5 {
            let fleckX: Float = rng.rangeFloat(-0.8, 0.9)
            let fleckY: Float = rng.rangeFloat(0.55, 1.15)
            let fleckZ: Float = rng.rangeFloat(0.45, 0.85)
            _ = addBox(width: 0.24, height: 0.18, depth: 0.14, color: fleckColor, x: fleckX, y: fleckY, z: fleckZ, parent: parent, emissive: true)
        }
    }

    // MARK: Building visuals

    func makeBuildingVisual(kind: BuildingKind, ghost: Bool) -> SCNNode {
        let root: SCNNode = SCNNode()
        let steel: UIColor = UIColor(rgb: 0x4A5560)
        let darkSteel: UIColor = UIColor(rgb: 0x333C45)
        let accent: UIColor = UIColor(rgb: 0xE07B39)
        let green: UIColor = UIColor(rgb: 0x2E9E6B)

        // Base plate (also the green/red validity plate on the ghost).
        let base: SCNNode = addBox(width: 3.1, height: 0.22, depth: 3.1, color: UIColor(rgb: 0x6B7680), x: 0, y: 0.11, z: 0, parent: root)
        base.name = "basePlate"

        switch kind {
        case .lumberExtractor:
            _ = addBox(width: 1.7, height: 1.15, depth: 1.7, color: green, x: 0, y: 0.8, z: -0.35, parent: root)
            _ = addBox(width: 0.28, height: 2.1, depth: 0.28, color: steel, x: -0.95, y: 1.25, z: 0.85, parent: root)
            _ = addBox(width: 0.28, height: 2.1, depth: 0.28, color: steel, x: 0.95, y: 1.25, z: 0.85, parent: root)
            _ = addBox(width: 2.2, height: 0.28, depth: 0.3, color: darkSteel, x: 0, y: 2.35, z: 0.85, parent: root)
            let saw: SCNNode = addCylinder(radius: 0.72, height: 0.1, color: UIColor(rgb: 0xD5DCE3), x: 0, y: 1.35, z: 0.85, parent: root)
            saw.name = "moving"
            saw.eulerAngles.z = Float.pi / 2
            let logOne: SCNNode = addCylinder(radius: 0.3, height: 1.7, color: UIColor(rgb: 0x9A6735), x: -0.55, y: 0.5, z: 1.15, parent: root)
            logOne.eulerAngles.z = Float.pi / 2
            let logTwo: SCNNode = addCylinder(radius: 0.3, height: 1.7, color: UIColor(rgb: 0x7A4E2A), x: 0.45, y: 0.5, z: 1.15, parent: root)
            logTwo.eulerAngles.z = Float.pi / 2
            _ = addSphere(radius: 0.16, color: UIColor(rgb: 0x7CFC9A), x: 0.7, y: 1.62, z: 0.52, parent: root, emissive: true)

        case .stoneMiner:
            _ = addBox(width: 1.9, height: 1.0, depth: 1.6, color: accent, x: 0, y: 0.72, z: -0.45, parent: root)
            _ = addBox(width: 0.3, height: 2.5, depth: 0.3, color: steel, x: -0.95, y: 1.45, z: 0.75, parent: root)
            _ = addBox(width: 0.3, height: 2.5, depth: 0.3, color: steel, x: 0.95, y: 1.45, z: 0.75, parent: root)
            _ = addBox(width: 2.25, height: 0.3, depth: 0.32, color: darkSteel, x: 0, y: 2.75, z: 0.75, parent: root)
            let drill: SCNNode = addCone(topRadius: 0.42, bottomRadius: 0.05, height: 1.7, color: UIColor(rgb: 0xB9C2CC), x: 0, y: 1.25, z: 0.75, parent: root)
            drill.name = "moving"
            drill.eulerAngles.x = Float.pi
            _ = addSphere(radius: 0.45, color: UIColor(rgb: 0x8B9299), x: -0.8, y: 0.4, z: 1.15, parent: root)
            _ = addSphere(radius: 0.36, color: UIColor(rgb: 0xA7AFB6), x: 0.15, y: 0.34, z: 1.3, parent: root)
            _ = addSphere(radius: 0.16, color: UIColor(rgb: 0xFFE08A), x: 0.75, y: 1.45, z: 0.38, parent: root, emissive: true)

        case .mineralDrill:
            _ = addBox(width: 2.0, height: 1.25, depth: 1.8, color: UIColor(rgb: 0x7A4E8F), x: 0, y: 0.85, z: -0.35, parent: root)
            _ = addCylinder(radius: 0.22, height: 3.4, color: steel, x: -1.0, y: 1.9, z: 0.8, parent: root)
            _ = addCylinder(radius: 0.22, height: 3.4, color: steel, x: 1.0, y: 1.9, z: 0.8, parent: root)
            _ = addBox(width: 2.35, height: 0.32, depth: 0.36, color: darkSteel, x: 0, y: 3.65, z: 0.8, parent: root)
            let drill: SCNNode = addCone(topRadius: 0.55, bottomRadius: 0.06, height: 2.3, color: UIColor(rgb: 0xD5DCE3), x: 0, y: 1.7, z: 0.8, parent: root)
            drill.name = "moving"
            drill.eulerAngles.x = Float.pi
            _ = addBox(width: 1.15, height: 0.75, depth: 0.9, color: accent, x: 0.75, y: 0.58, z: 1.1, parent: root)
            _ = addSphere(radius: 0.2, color: UIColor(rgb: 0xB07FE8), x: 0.75, y: 1.1, z: 1.1, parent: root, emissive: true)
            _ = addSphere(radius: 0.16, color: UIColor(rgb: 0xFF9DE2), x: -0.8, y: 1.72, z: 0.58, parent: root, emissive: true)

        case .refinery:
            _ = addBox(width: 2.3, height: 1.9, depth: 2.0, color: UIColor(rgb: 0x8A4A3A), x: 0, y: 1.17, z: -0.2, parent: root)
            _ = addBox(width: 2.5, height: 0.3, depth: 2.2, color: darkSteel, x: 0, y: 2.27, z: -0.2, parent: root)
            _ = addCylinder(radius: 0.34, height: 1.9, color: steel, x: -0.7, y: 3.25, z: -0.65, parent: root)
            _ = addCylinder(radius: 0.44, height: 0.3, color: darkSteel, x: -0.7, y: 4.25, z: -0.65, parent: root)
            let fireDoor: SCNNode = addBox(width: 0.95, height: 0.95, depth: 0.14, color: UIColor(rgb: 0xFF8A3D), x: 0, y: 0.95, z: 0.84, parent: root, emissive: true)
            fireDoor.name = "moving"
            _ = addCylinder(radius: 0.62, height: 1.55, color: UIColor(rgb: 0xB9C2CC), x: 1.05, y: 1.0, z: 0.55, parent: root)
            let pipe: SCNNode = addCylinder(radius: 0.14, height: 1.5, color: accent, x: 0.62, y: 2.0, z: 0.35, parent: root)
            pipe.eulerAngles.z = Float.pi / 2.6
            _ = addSphere(radius: 0.16, color: UIColor(rgb: 0xFFE08A), x: -0.9, y: 1.95, z: 0.84, parent: root, emissive: true)

        case .storage:
            _ = addCylinder(radius: 1.25, height: 3.1, color: UIColor(rgb: 0xC7CDD4), x: 0, y: 1.77, z: 0, parent: root)
            _ = addCone(topRadius: 0.12, bottomRadius: 1.45, height: 0.95, color: accent, x: 0, y: 3.8, z: 0, parent: root)
            _ = addCylinder(radius: 1.3, height: 0.22, color: steel, x: 0, y: 1.05, z: 0, parent: root)
            _ = addCylinder(radius: 1.3, height: 0.22, color: steel, x: 0, y: 2.45, z: 0, parent: root)
            _ = addBox(width: 0.75, height: 1.15, depth: 0.14, color: darkSteel, x: 0, y: 0.82, z: 1.24, parent: root)
            _ = addSphere(radius: 0.15, color: UIColor(rgb: 0x7CFC9A), x: 0, y: 1.62, z: 1.3, parent: root, emissive: true)

        case .solarPanel:
            _ = addCylinder(radius: 0.18, height: 1.5, color: steel, x: 0, y: 0.95, z: 0, parent: root)
            _ = addBox(width: 0.9, height: 0.55, depth: 0.7, color: darkSteel, x: 0, y: 0.48, z: 0.75, parent: root)
            let panel: SCNNode = SCNNode()
            panel.position = SCNVector3(x: 0, y: 1.95, z: 0)
            panel.eulerAngles.x = -0.55
            _ = addBox(width: 2.9, height: 0.12, depth: 2.0, color: UIColor(rgb: 0x2456A6), x: 0, y: 0, z: 0, parent: panel)
            for i in -1...1 {
                _ = addBox(width: 0.07, height: 0.05, depth: 1.95, color: UIColor(rgb: 0x9FD8F2), x: Float(i) * 0.95, y: 0.09, z: 0, parent: panel, emissive: true)
            }
            _ = addBox(width: 2.85, height: 0.05, depth: 0.07, color: UIColor(rgb: 0x9FD8F2), x: 0, y: 0.09, z: 0, parent: panel, emissive: true)
            root.addChildNode(panel)
            _ = addSphere(radius: 0.15, color: UIColor(rgb: 0xFFE08A), x: 0, y: 0.95, z: 1.12, parent: root, emissive: true)

        case .conveyor:
            _ = addBox(width: 1.25, height: 0.22, depth: 3.2, color: UIColor(rgb: 0x2B3138), x: 0, y: 0.72, z: 0, parent: root)
            _ = addBox(width: 0.16, height: 0.42, depth: 3.2, color: accent, x: -0.72, y: 0.82, z: 0, parent: root)
            _ = addBox(width: 0.16, height: 0.42, depth: 3.2, color: accent, x: 0.72, y: 0.82, z: 0, parent: root)
            for i in 0..<4 {
                let rollerZ: Float = -1.2 + Float(i) * 0.8
                let roller: SCNNode = addCylinder(radius: 0.17, height: 1.2, color: UIColor(rgb: 0xB9C2CC), x: 0, y: 0.62, z: rollerZ, parent: root)
                roller.eulerAngles.z = Float.pi / 2
                if i == 1 {
                    roller.name = "moving"
                }
            }
            _ = addBox(width: 0.18, height: 0.65, depth: 0.18, color: steel, x: -0.55, y: 0.32, z: -1.35, parent: root)
            _ = addBox(width: 0.18, height: 0.65, depth: 0.18, color: steel, x: 0.55, y: 0.32, z: -1.35, parent: root)
            _ = addBox(width: 0.18, height: 0.65, depth: 0.18, color: steel, x: -0.55, y: 0.32, z: 1.35, parent: root)
            _ = addBox(width: 0.18, height: 0.65, depth: 0.18, color: steel, x: 0.55, y: 0.32, z: 1.35, parent: root)
            for stripeIndex in 0..<4 {
                let stripe: SCNNode = addBox(width: 1.15, height: 0.06, depth: 0.28, color: UIColor(rgb: 0xFFD166), x: 0, y: 0.86, z: -1.35 + Float(stripeIndex) * 0.9, parent: root)
                stripe.name = "stripe\(stripeIndex)"
            }
            _ = addBox(width: 0.62, height: 0.5, depth: 0.62, color: UIColor(rgb: 0x9A6735), x: 0, y: 1.08, z: -0.55, parent: root)
            _ = addBox(width: 0.5, height: 0.42, depth: 0.5, color: UIColor(rgb: 0x8B9299), x: 0, y: 1.04, z: 0.75, parent: root)

        case .craftingTable:
            _ = addBox(width: 2.5, height: 0.28, depth: 1.7, color: UIColor(rgb: 0x9A6735), x: 0, y: 1.02, z: 0, parent: root)
            _ = addBox(width: 2.5, height: 0.16, depth: 1.7, color: UIColor(rgb: 0x7A4E2A), x: 0, y: 0.82, z: 0, parent: root)
            let legOffsets: [(Float, Float)] = [(-1.05, -0.65), (1.05, -0.65), (-1.05, 0.65), (1.05, 0.65)]
            for offset in legOffsets {
                _ = addBox(width: 0.24, height: 0.85, depth: 0.24, color: UIColor(rgb: 0x5C3D21), x: offset.0, y: 0.42, z: offset.1, parent: root)
            }
            // Grid top like a crafting grid, plus tools and a lamp.
            for gridIndex in -1...1 {
                _ = addBox(width: 0.07, height: 0.05, depth: 1.6, color: UIColor(rgb: 0x5C3D21), x: Float(gridIndex) * 0.62, y: 1.19, z: 0, parent: root)
                _ = addBox(width: 2.4, height: 0.05, depth: 0.07, color: UIColor(rgb: 0x5C3D21), x: 0, y: 1.19, z: Float(gridIndex) * 0.5, parent: root)
            }
            let hammer: SCNNode = addBox(width: 0.11, height: 0.11, depth: 0.85, color: UIColor(rgb: 0x8A5A33), x: -0.65, y: 1.26, z: 0.25, parent: root)
            hammer.eulerAngles.y = 0.6
            _ = addBox(width: 0.42, height: 0.2, depth: 0.2, color: UIColor(rgb: 0xB9C2CC), x: -0.92, y: 1.3, z: 0.55, parent: root)
            _ = addBox(width: 0.5, height: 0.38, depth: 0.5, color: UIColor(rgb: 0xE07B39), x: 0.72, y: 1.36, z: -0.35, parent: root)
            _ = addCylinder(radius: 0.07, height: 1.15, color: steel, x: 1.08, y: 1.7, z: -0.62, parent: root)
            let lamp: SCNNode = addSphere(radius: 0.22, color: UIColor(rgb: 0xFFE08A), x: 1.08, y: 2.38, z: -0.62, parent: root, emissive: true)
            lamp.name = "moving"
            _ = addBox(width: 1.7, height: 0.55, depth: 0.14, color: UIColor(rgb: 0x39434D), x: 0, y: 1.62, z: -0.78, parent: root)
            _ = addBox(width: 0.34, height: 0.34, depth: 0.08, color: UIColor(rgb: 0x63E6BE), x: -0.5, y: 1.62, z: -0.69, parent: root, emissive: true)
            _ = addBox(width: 0.34, height: 0.34, depth: 0.08, color: UIColor(rgb: 0xFFD166), x: 0, y: 1.62, z: -0.69, parent: root, emissive: true)
            _ = addBox(width: 0.34, height: 0.34, depth: 0.08, color: UIColor(rgb: 0xFF9DE2), x: 0.5, y: 1.62, z: -0.69, parent: root, emissive: true)

        case .robot, .fighterRobot:
            let robotVisual: SCNNode = makeRobotVisual(accentColor: kind == .fighterRobot ? UIColor(rgb: 0xC0392B) : green, fighter: kind == .fighterRobot)
            robotVisual.position = SCNVector3(x: 0, y: 0.22, z: 0)
            root.addChildNode(robotVisual)
        }

        if ghost {
            root.opacity = 0.72
        }
        return root
    }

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
        let healthBar: SCNNode = addBox(width: 1.18, height: 0.11, depth: 0.07, color: UIColor(rgb: 0x35C759), x: 0, y: 3.05, z: 0.02, parent: root, emissive: true)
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
