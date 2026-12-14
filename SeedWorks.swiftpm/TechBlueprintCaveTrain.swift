import Foundation
import SceneKit
import UIKit

// v14: tech tree, blueprint stamp, caves, trains.

struct TechNode {
    let id: String
    let title: String
    let detail: String
    let cost: [(ResourceKind, Int)]
    var branch: String? = nil
    var requiredCore: Int = 3
    var prerequisite: String? = nil
}

struct CopiedPiece {
    let kind: BuildingKind
    let dx: Float
    let dz: Float
    let rotation: Float
}

extension GameModel {

    var allTech: [TechNode] {
        return [
            TechNode(id: "fastBelts", title: "Fast Belts", detail: "Belt items 60% faster, belt-fed machines work faster [branch: production]",
                     cost: [(.copperWire, 12), (.ironPlate, 4)], branch: "production"),
            TechNode(id: "extractorMk2", title: "Strong Extractors", detail: "All extractors +50% speed [branch: production]",
                     cost: [(.ironPlate, 10), (.crystal, 2)], branch: "production"),
            TechNode(id: "solarMk2", title: "Solar Mk2", detail: "Solar panels +1 more each (still weak!)",
                     cost: [(.copperWire, 16), (.crystal, 2)]),
            TechNode(id: "coalEfficiency", title: "Coal Efficiency", detail: "Generators +1000 power, burn coal slower [branch: power]",
                     cost: [(.gear, 4), (.ironPlate, 8)], branch: "power"),
            TechNode(id: "solarArray", title: "Solar Array", detail: "Solar panels +2 more each (still weak!) [branch: power]",
                     cost: [(.copperWire, 24), (.crystal, 2)], branch: "power",
                     prerequisite: "solarMk2"),
            TechNode(id: "robotMk2", title: "Robot Mk2", detail: "Helper robots carry 18, battery drains slower",
                     cost: [(.ironPlate, 12), (.copperWire, 16), (.crystal, 3)]),
            TechNode(id: "robotHauler", title: "Robot Hauler", detail: "Helper robots carry +12 more [branch: robot]",
                     cost: [(.gear, 5), (.ironPlate, 6)], branch: "robot"),
            TechNode(id: "robotMiner", title: "Robot Miner", detail: "Helper robots harvest much faster [branch: robot]",
                     cost: [(.gear, 5), (.copperWire, 10)], branch: "robot"),
            TechNode(id: "deepDrill", title: "Deep Drill", detail: "Drills rarely find crystal underground",
                     cost: [(.ironPlate, 14), (.crystal, 4)], requiredCore: 4)
        ]
    }

    /// Why a tech cannot be researched right now (nil = can).
    /// Branch rivals lock each other; already-owned rivals from
    /// old saves keep working (grandfathered, never removed).
    func techLockedReason(_ tech: TechNode) -> String? {
        if unlockedTech.contains(tech.id) { return "Researched" }
        if let branch = tech.branch {
            for other in allTech where other.branch == branch && other.id != tech.id {
                if unlockedTech.contains(other.id) {
                    return "Locked: you chose \(other.title)"
                }
            }
        }
        if coreLevel < tech.requiredCore {
            return "Needs Core Lv \(tech.requiredCore) (\(eraName(tech.requiredCore)) era)"
        }
        if let prerequisite = tech.prerequisite, !unlockedTech.contains(prerequisite) {
            let name: String = allTech.first(where: { $0.id == prerequisite })?.title ?? prerequisite
            return "Research \(name) first"
        }
        return nil
    }

    func research(_ tech: TechNode) {
        if unlockedTech.contains(tech.id) {
            showMessage("\(tech.title) already researched.")
            return
        }
        var nearTable: Bool = false
        for building in buildings where building.kind == .researchTable {
            if distanceXZ(playerPosition, building.position) < 7 { nearTable = true }
        }
        if !nearTable {
            showMessage("Stand near a Research Table to research.")
            return
        }
        if let reason = techLockedReason(tech) {
            showMessage("\(tech.title): \(reason)", seconds: 4)
            return
        }
        if !canAfford(cost: tech.cost) {
            showMessage("Research \(tech.title) needs \(formatCostText(for: tech.cost))")
            return
        }
        for item in tech.cost {
            if !worldCreative { inventory[item.0] = amount(item.0) - item.1 }
        }
        unlockedTech.insert(tech.id)
        refreshPower()
        showMessage("Researched \(tech.title)! \(tech.detail)", seconds: 5)
        saveGame()
    }

    // MARK: Blueprint stamp

    func copyBlueprint() {
        copiedLayout = []
        for building in buildings {
            let dx: Float = building.position.x - playerPosition.x
            let dz: Float = building.position.z - playerPosition.z
            if abs(dx) <= 13 && abs(dz) <= 13 && building.kind != .robot && building.kind != .fighterRobot && building.kind != .trainCart && building.kind != .cavePortal {
                copiedLayout.append(CopiedPiece(kind: building.kind, dx: dx, dz: dz, rotation: building.rotation))
            }
        }
        if copiedLayout.isEmpty {
            showMessage("Nothing near you to copy. Stand in your machine setup.")
        } else {
            showMessage("Blueprint copied: \(copiedLayout.count) pieces. Go elsewhere and Paste.", seconds: 4)
        }
    }

    func pasteBlueprint() {
        if copiedLayout.isEmpty {
            showMessage("Copy a blueprint first.")
            return
        }
        for piece in copiedLayout {
            if let locked = eraLockedReason(for: piece.kind) {
                showMessage("Blueprint contains locked pieces: \(locked)", seconds: 4)
                return
            }
        }
        // Only charge for pieces that can actually be placed
        // (blocked pieces used to eat materials, swarm v16).
        var placeable: [(CopiedPiece, SCNVector3)] = []
        for piece in copiedLayout {
            let position: SCNVector3 = SCNVector3(x: playerPosition.x + piece.dx, y: 0, z: playerPosition.z + piece.dz)
            var blocked: Bool = distanceXZ(position, corePosition) < 3.5
            for building in buildings {
                if distanceXZ(position, building.position) < 1.6 { blocked = true }
            }
            for other in placeable {
                if distanceXZ(position, other.1) < 1.6 { blocked = true }
            }
            if !blocked {
                placeable.append((piece, position))
            }
        }
        if placeable.isEmpty {
            showMessage("No room here: every blueprint piece is blocked.")
            return
        }
        var totalCost: [ResourceKind: Int] = [:]
        for entry in placeable {
            for item in entry.0.kind.cost {
                totalCost[item.0] = (totalCost[item.0] ?? 0) + item.1
            }
        }
        for (kind, count) in totalCost {
            if amount(kind) < count {
                showMessage("Paste needs \(count) \(kind.title) total. You have \(amount(kind)).")
                return
            }
        }
        for (kind, count) in totalCost {
            inventory[kind] = amount(kind) - count
        }
        for entry in placeable {
            let piece: CopiedPiece = entry.0
            let position: SCNVector3 = entry.1
            let visual: SCNNode = makeBuildingVisual(kind: piece.kind, ghost: false)
            visual.position = position
            visual.eulerAngles.y = piece.rotation
            scene.rootNode.addChildNode(visual)
            let output: ResourceKind? = piece.kind.isExtractor
                ? outputKindForExtractor(kind: piece.kind, at: position, rotation: piece.rotation)
                : nil
            buildings.append(Building(id: UUID(), kind: piece.kind, position: position,
                                      rotation: piece.rotation, outputKind: output, node: visual))
        }
        refreshPower()
        showMessage("Blueprint pasted: \(placeable.count)/\(copiedLayout.count) pieces built!", seconds: 4)
        saveGame()
    }

    // MARK: Caves

    var caveCenter: SCNVector3 { return SCNVector3(x: 2000, y: 0, z: 2000) }

    func enterCave() {
        if inCave {
            playerPosition = caveReturnPosition
            inCave = false
            showMessage("Back on the surface.")
            saveGame()
            return
        }
        var nearPortal: Bool = false
        for building in buildings where building.kind == .cavePortal {
            if distanceXZ(playerPosition, building.position) < 6 { nearPortal = true }
        }
        if !nearPortal {
            showMessage("Build a Cave Portal and stand near it.")
            return
        }
        caveReturnPosition = playerPosition
        inCave = true
        if !caveBuilt {
            buildCave()
            caveBuilt = true
        }
        playerPosition = SCNVector3(x: caveCenter.x, y: 0, z: caveCenter.z + 14)
        showMessage("Deep cave. Rare ores everywhere, but it is dark and dangerous. Portal behind you exits.", seconds: 5)
        saveGame()
    }

    func buildCave() {
        let root: SCNNode = SCNNode()
        root.position = caveCenter
        scene.rootNode.addChildNode(root)
        _ = addCylinder(radius: 26, height: 0.4, color: UIColor(rgb: 0x2E2A33), x: 0, y: -0.2, z: 0, parent: root)
        var rng: SeedRNG = SeedRNG(seed: UInt64(seed) &+ 999)
        for index in 0..<26 {
            let angle: Float = rng.nextFloat() * Float.pi * 2
            let radius: Float = 20 + rng.nextFloat() * 7
            let height: Float = 6 + rng.nextFloat() * 9
            _ = addCone(topRadius: 0.4, bottomRadius: 2.6, height: height, color: UIColor(rgb: 0x3A3542),
                        x: sinf(angle) * radius, y: height / 2, z: cosf(angle) * radius, parent: root)
            _ = index
        }
        // Exit portal + rich ore nodes.
        let portalVisual: SCNNode = makeBuildingVisual(kind: .cavePortal, ghost: false)
        portalVisual.position = SCNVector3(x: caveCenter.x, y: 0, z: caveCenter.z + 18)
        scene.rootNode.addChildNode(portalVisual)
        buildings.append(Building(id: UUID(), kind: .cavePortal,
                                  position: portalVisual.position, rotation: 0,
                                  outputKind: nil, node: portalVisual))
        let kinds: [NodeKind] = [.crystal, .iron, .copper, .coal, .crystal, .iron]
        for index in 0..<14 {
            let angle: Float = Float(index) / 14 * Float.pi * 2
            let radius: Float = 8 + Float(index % 3) * 5
            let position: SCNVector3 = SCNVector3(x: caveCenter.x + sinf(angle) * radius, y: 0,
                                                  z: caveCenter.z + cosf(angle) * radius)
            let kind: NodeKind = kinds[index % kinds.count]
            var visualRNG: SeedRNG = SeedRNG(seed: UInt64(index * 7 + 3))
            let visual: SCNNode = makeResourceVisual(kind: kind, rng: &visualRNG)
            visual.position = position
            scene.rootNode.addChildNode(visual)
            let id: String = "cave-\(index)"
            resources[id] = ResourceNode(id: id, kind: kind, amount: kind.startingAmount * 2,
                                         position: position, node: visual,
                                         chunk: ChunkKey(x: 999, z: 999), baseScale: 1.3)
        }
        // Cave guardians.
        for index in 0..<4 {
            let guardPosition: SCNVector3 = SCNVector3(x: caveCenter.x + Float(index - 2) * 6, y: 0, z: caveCenter.z - 8)
            let visual: (SCNNode, SCNNode) = makeEnemyVisual(brute: index == 3)
            visual.0.position = guardPosition
            scene.rootNode.addChildNode(visual.0)
            let enemy: Enemy = Enemy(id: "cave-guard\(index)", lairID: "cave", position: guardPosition,
                                     home: caveCenter, health: index == 3 ? 260 : 110,
                                     node: visual.0, healthBar: visual.1)
            enemies.append(enemy)
        }
    }

    // MARK: Trains

    func updateTrains(dt: Float) {
        let stations: [Building] = buildings.filter { $0.kind == .trainStation }
        if stations.count < 2 { return }
        let railCount: Int = countBuildings(.rail)
        for cart in trainCarts {
            guard let from = stations.first(where: { $0.id == cart.fromID }),
                  let to = stations.first(where: { $0.id == cart.toID }) else { continue }
            let distance: Float = distanceXZ(from.position, to.position)
            if Float(railCount) < distance / 5 {
                continue
            }
            cart.progress += dt * 7 / max(1, distance)
            if cart.progress >= 1 {
                cart.progress = 0
                let oldFrom: UUID = cart.fromID
                cart.fromID = cart.toID
                cart.toID = oldFrom
                // Unload at arrival station into storage.
                if let kind = cart.cargoKind, cart.cargoAmount > 0 {
                    for _ in 0..<cart.cargoAmount {
                        _ = addResource(kind, 1, ignoreCapacity: true)
                    }
                    showMessage("Train delivered \(cart.cargoAmount) \(kind.title)!")
                    cart.cargoAmount = 0
                    cart.cargoKind = nil
                }
                // Load from departure station buffer.
                if let departure = buildings.first(where: { $0.id == cart.fromID }),
                   departure.buffer > 0, let kind = departure.bufferKind {
                    cart.cargoKind = kind
                    cart.cargoAmount = min(30, departure.buffer)
                    departure.buffer -= cart.cargoAmount
                    if departure.buffer == 0 { departure.bufferKind = nil }
                }
            }
            let x: Float = from.position.x + (to.position.x - from.position.x) * cart.progress
            let z: Float = from.position.z + (to.position.z - from.position.z) * cart.progress
            cart.node.position = SCNVector3(x: x, y: 0, z: z)
            cart.node.eulerAngles.y = atan2f(to.position.x - from.position.x, to.position.z - from.position.z)
        }
    }

    func spawnTrainCartIfNeeded() {
        let stations: [Building] = buildings.filter { $0.kind == .trainStation }
        if stations.count >= 2 && trainCarts.isEmpty {
            let visual: SCNNode = makeBuildingVisual(kind: .trainCart, ghost: false)
            visual.position = stations[0].position
            scene.rootNode.addChildNode(visual)
            trainCarts.append(TrainCart(id: UUID(), fromID: stations[0].id, toID: stations[1].id,
                                        progress: 0, cargoKind: nil, cargoAmount: 0, node: visual))
            showMessage("Train cart ready! It hauls station buffers between your two stations.", seconds: 4)
        }
    }
}

final class TrainCart {
    let id: UUID
    var fromID: UUID
    var toID: UUID
    var progress: Float
    var cargoKind: ResourceKind?
    var cargoAmount: Int
    let node: SCNNode
    init(id: UUID, fromID: UUID, toID: UUID, progress: Float,
         cargoKind: ResourceKind?, cargoAmount: Int, node: SCNNode) {
        self.id = id
        self.fromID = fromID
        self.toID = toID
        self.progress = progress
        self.cargoKind = cargoKind
        self.cargoAmount = cargoAmount
        self.node = node
    }
}
