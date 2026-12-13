import Foundation
import SceneKit
import UIKit

// Building confirmation and machine production, split from GameActions.swift for build speed.

extension GameModel {
    func confirmBuild() {
        guard let kind = selectedBuilding else { return }
        updatePreview()
        if !buildValid {
            showMessage(buildHint)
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
            let output: ResourceKind? = outputKindForExtractor(kind: kind, at: previewPosition)
            let building: Building = Building(id: UUID(), kind: kind, position: previewPosition, rotation: previewRotation, outputKind: output, node: visual)
            buildings.append(building)
            if kind == .storage {
                showMessage("🛢️ Storage increased to \(storageCapacity).", seconds: 3)
            } else if kind == .craftingTable {
                showMessage("🔨 Crafting Table placed! Stand near it and tap 🔨 Craft.", seconds: 4)
            } else if kind == .solarPanel {
                showMessage("☀️ Power is now \(powerUsed)/\(powerGenerated).", seconds: 3)
            } else {
                showMessage("\(kind.icon) \(kind.title) built!", seconds: 3)
            }
        }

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
                for stripeIndex in 0..<4 {
                    if let stripe = building.node.childNode(withName: "stripe\(stripeIndex)", recursively: false) {
                        building.stripeNodes.append(stripe)
                    }
                }
            }
            // Animate the moving part.
            if let moving = building.movingNode {
                switch building.kind {
                case .lumberExtractor:
                    moving.eulerAngles.x += dt * 9
                case .stoneMiner, .mineralDrill:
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

            var factor: Float = powerFactor
            if building.kind != .conveyor {
                for conveyorPosition in conveyorPositions {
                    if distanceSquaredXZ(building.position, conveyorPosition) <= 64 {
                        factor *= 1.5
                        break
                    }
                }
            }
            building.timer += dt * factor

            switch building.kind {
            case .lumberExtractor:
                if building.timer >= 3.5 {
                    if produceResource(.wood, from: building) {
                        building.timer = 0
                    } else {
                        building.timer = 3.5
                    }
                }
            case .stoneMiner:
                if building.timer >= 4.0 {
                    if produceResource(.stone, from: building) {
                        building.timer = 0
                    } else {
                        building.timer = 4.0
                    }
                }
            case .mineralDrill:
                if building.timer >= 5.0 {
                    let output: ResourceKind = building.outputKind ?? .ironOre
                    if produceResource(output, from: building) {
                        building.timer = 0
                    } else {
                        building.timer = 5.0
                    }
                }
            case .refinery:
                if building.timer >= 4.0 {
                    var refined: Bool = false
                    // Alternate iron and copper so neither recipe starves.
                    let preferIron: Bool = !building.refineryFlip
                    if preferIron && amount(.ironOre) >= 2 && totalStored < storageCapacity {
                        inventory[.ironOre] = amount(.ironOre) - 2
                        _ = produceResource(.ironPlate, from: building, ignoreCapacity: true)
                        refined = true
                    } else if amount(.copperOre) >= 1 && totalStored < storageCapacity {
                        inventory[.copperOre] = amount(.copperOre) - 1
                        _ = produceResource(.copperWire, from: building, ignoreCapacity: true)
                        _ = produceResource(.copperWire, from: building, ignoreCapacity: true)
                        refined = true
                    } else if amount(.ironOre) >= 2 && totalStored < storageCapacity {
                        inventory[.ironOre] = amount(.ironOre) - 2
                        _ = produceResource(.ironPlate, from: building, ignoreCapacity: true)
                        refined = true
                    }
                    if refined {
                        building.refineryFlip = !building.refineryFlip
                    }
                    if refined {
                        totalRefined += 1
                        building.timer = 0
                        checkObjectives()
                    } else {
                        building.timer = 2.0
                    }
                }
            case .storage, .solarPanel, .conveyor, .robot, .fighterRobot, .craftingTable:
                building.timer = 0
            }
        }
    }
}
