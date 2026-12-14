import Foundation
import SceneKit
import UIKit

// Building confirmation and machine production, split from GameActions.swift for build speed.

extension GameModel {
    func confirmBuild() {
        guard let kind = selectedBuilding else { return }
        if let locked = eraLockedReason(for: kind) {
            showMessage(locked, seconds: 4)
            cancelBuild()
            return
        }
        updatePreview()
        if !buildValid {
            showMessage(buildHint)
            return
        }
        if (kind == .robot || kind == .fighterRobot) && countBuildings(.chargingStation) == 0 {
            showMessage("🔋 Build a Charging Station first! Robots need it to charge.")
            cancelBuild()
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
            let output: ResourceKind? = outputKindForExtractor(kind: kind, at: previewPosition, rotation: previewRotation)
            let building: Building = Building(id: UUID(), kind: kind, position: previewPosition, rotation: previewRotation, outputKind: output, node: visual)
            buildings.append(building)
            if kind == .storage {
                showMessage("📦 Big Chest placed! Storage is now \(storageCapacity). Belts and robots can connect to it.", seconds: 4)
            } else if kind == .craftingTable {
                showMessage("🔨 Crafting Table placed! Stand near it and open 📦 Inventory.", seconds: 4)
            } else if kind == .solarPanel {
                showMessage("☀️ Power is now \(powerUsed)/\(powerGenerated).", seconds: 3)
            } else {
                showMessage("\(kind.icon) \(kind.title) built!", seconds: 3)
            }
        }

        refreshPower()
        spawnTrainCartIfNeeded()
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
        powerRefreshTimer += dt
        if powerRefreshTimer > 1.0 {
            powerRefreshTimer = 0
            refreshPower()
        }
        updateGenerators(dt: dt)
        updateBatteries(dt: dt)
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
                building.bufferNode = building.node.childNode(withName: "bufferCrate", recursively: false)
                for stripeIndex in 0..<4 {
                    if let stripe = building.node.childNode(withName: "stripe\(stripeIndex)", recursively: false) {
                        building.stripeNodes.append(stripe)
                    }
                }
            }
            // Output crate grows as items wait for a belt or your hands.
            if let crate = building.bufferNode {
                let fill: Float = building.buffer > 0 ? 0.35 + Float(min(building.buffer, 10)) * 0.09 : 0.01
                crate.scale = SCNVector3(x: fill, y: fill, z: fill)
                crate.isHidden = building.buffer == 0
            }
            // Animate only while powered (v19).
            if let moving = building.movingNode,
               building.kind.powerUse == 0 || building.powered {
                switch building.kind {
                case .lumberExtractor:
                    moving.eulerAngles.x += dt * 9
                case .stoneMiner, .mineralDrill, .coalExtractor:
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

            // Unpowered-by-design things (beehive, campfire) never
            // slow down just because the grid is overloaded.
            var factor: Float = building.kind.powerUse > 0 ? powerFactor : 1
            if building.kind.powerUse > 0 && !building.powered {
                factor = 0
            }
            factor *= 1 + Float(building.level - 1) * 0.6
            if building.kind.isExtractor && unlockedTech.contains("extractorMk2") { factor *= 1.5 }
            if building.kind != .conveyor {
                for conveyorPosition in conveyorPositions {
                    if distanceSquaredXZ(building.position, conveyorPosition) <= 64 {
                        factor *= unlockedTech.contains("fastBelts") ? 1.9 : 1.5
                        break
                    }
                }
            }
            if building.kind != .generator { building.timer += dt * factor }

            switch building.kind {
            case .lumberExtractor:
                // Extractors only work on what they face.
                if facedResource(kind: building.kind, at: building.position, rotation: building.rotation) == nil {
                    building.timer = 0
                } else if building.timer >= 3.5 {
                    if produceResource(.wood, from: building) {
                        building.timer = 0
                    } else {
                        building.timer = 3.5
                    }
                }
            case .stoneMiner:
                if facedResource(kind: building.kind, at: building.position, rotation: building.rotation) == nil {
                    building.timer = 0
                } else if building.timer >= 4.0 {
                    if produceResource(.stone, from: building) {
                        building.timer = 0
                    } else {
                        building.timer = 4.0
                    }
                }
            case .coalExtractor:
                if facedResource(kind: building.kind, at: building.position, rotation: building.rotation) == nil {
                    building.timer = 0
                } else if building.timer >= 3.2 {
                    if produceResource(.coal, from: building) {
                        building.timer = 0
                    } else {
                        building.timer = 3.2
                    }
                }
            case .mineralDrill:
                if facedResource(kind: building.kind, at: building.position, rotation: building.rotation) == nil {
                    building.timer = 0
                } else if building.timer >= 5.0 {
                    let faced = facedResource(kind: building.kind, at: building.position, rotation: building.rotation)
                    var output: ResourceKind = faced?.kind.resource ?? building.outputKind ?? .ironOre
                    if unlockedTech.contains("deepDrill") && Float.random(in: 0..<1) < 0.03 {
                        output = .crystal
                    }
                    if produceResource(output, from: building) {
                        building.timer = 0
                    } else {
                        building.timer = 5.0
                    }
                }
            case .refinery:
                // CLEAR system: ore + coal arrive at the green INPUT
                // (belt or by hand), plates/wire leave at the orange
                // OUTPUT. Nothing is taken from global storage.
                if building.timer >= 4.0 {
                    var refined: Bool = false
                    let preferIron: Bool = !building.refineryFlip
                    if building.inputCoal >= 1 && preferIron && building.inputIron >= 2 {
                        building.inputIron -= 2
                        building.inputCoal -= 1
                        if produceResource(.ironPlate, from: building, ignoreCapacity: true) {
                            refined = true
                        } else {
                            building.inputIron += 2
                            building.inputCoal += 1
                        }
                    } else if building.inputCoal >= 1 && building.inputGold >= 2 {
                        building.inputGold -= 2
                        building.inputCoal -= 1
                        if produceResource(.goldBar, from: building, ignoreCapacity: true) {
                            refined = true
                        } else {
                            building.inputGold += 2
                            building.inputCoal += 1
                        }
                    } else if building.inputCoal >= 1 && building.inputCopper >= 1 {
                        building.inputCopper -= 1
                        building.inputCoal -= 1
                        let first: Bool = produceResource(.copperWire, from: building, ignoreCapacity: true)
                        let second: Bool = produceResource(.copperWire, from: building, ignoreCapacity: true)
                        if first || second {
                            refined = true
                        } else {
                            building.inputCopper += 1
                            building.inputCoal += 1
                        }
                    } else if building.inputCoal >= 1 && building.inputIron >= 2 {
                        building.inputIron -= 2
                        building.inputCoal -= 1
                        if produceResource(.ironPlate, from: building, ignoreCapacity: true) {
                            refined = true
                        } else {
                            building.inputIron += 2
                            building.inputCoal += 1
                        }
                    }
                    if refined {
                        building.refineryFlip = !building.refineryFlip
                        totalRefined += 1
                        building.timer = 0
                        checkObjectives()
                    } else {
                        building.timer = 2.0
                    }
                }
            case .gearCrafter:
                // Two materials: 1 iron plate + 2 copper wire -> 1 gear.
                // inputIron counts plates, inputCopper counts wire here.
                if building.timer >= 3.5 {
                    if building.inputIron >= 1 && building.inputCopper >= 2 {
                        building.inputIron -= 1
                        building.inputCopper -= 2
                        if !produceResource(.gear, from: building, ignoreCapacity: true) {
                            building.inputIron += 1
                            building.inputCopper += 2
                        }
                        building.timer = 0
                    } else {
                        building.timer = 1.8
                    }
                }
            case .storage:
                // A belt whose start touches the chest and points away
                // pulls items out of storage, one every few seconds.
                if building.timer >= 3.0 {
                    building.timer = 0
                    chestOutput(from: building)
                }
            case .sawmill:
                if building.timer >= 3.0 {
                    if building.inputWood >= 2 {
                        building.inputWood -= 2
                        var made: Int = 0
                        for _ in 0..<3 {
                            if produceResource(.plank, from: building, ignoreCapacity: true) { made += 1 }
                        }
                        if made == 0 { building.inputWood += 2 }
                        building.timer = 0
                    } else {
                        building.timer = 1.5
                    }
                }
            case .crusher:
                if building.timer >= 4.0 {
                    if building.inputStone >= 2 {
                        building.inputStone -= 2
                        var madeAny: Bool = false
                        for _ in 0..<2 {
                            let roll: Float = Float.random(in: 0..<1)
                            let output: ResourceKind = roll < 0.45 ? .ironOre : (roll < 0.8 ? .copperOre : .coal)
                            if produceResource(output, from: building, ignoreCapacity: true) {
                                madeAny = true
                            }
                        }
                        if !madeAny {
                            building.inputStone += 2
                        }
                        building.timer = 0
                    } else {
                        building.timer = 2.0
                    }
                }
            case .generator:
                break
            case .solarPanel, .conveyor, .robot, .fighterRobot, .craftingTable,
                 .floor, .wall, .windowWall, .door, .roof, .fence,
                 .chargingStation, .repeater, .bed, .lampPost,
                 .stairs, .stoneWall, .stoneFloor,
                 .campfire, .stove, .sprinkler, .researchTable,
                 .cavePortal, .rail, .trainStation, .trainCart, .battery:
                break
            case .beehive:
                if building.timer >= 14 {
                    building.timer = 0
                    var nearTrees: Int = 0
                    for resource in resources.values where resource.kind == .tree {
                        if distanceXZ(building.position, resource.position) < 14 { nearTrees += 1 }
                    }
                    let gain: Int = nearTrees >= 3 ? 2 : 1
                    if building.buffer < 8 {
                        building.buffer = min(8, building.buffer + gain)
                        building.bufferKind = .honey
                    }
                }
            }
        }
    }
}
