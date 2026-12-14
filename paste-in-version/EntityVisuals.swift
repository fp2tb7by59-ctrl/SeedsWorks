import Foundation
import SceneKit
import UIKit

// Building/enemy/villager visuals, split from GameWorld.swift for build speed.

extension GameModel {

    // MARK: Building visuals

    func makeBuildingVisual(kind: BuildingKind, ghost: Bool) -> SCNNode {
        let root: SCNNode = SCNNode()
        let steel: UIColor = UIColor(rgb: 0x4A5560)
        let darkSteel: UIColor = UIColor(rgb: 0x333C45)
        let accent: UIColor = UIColor(rgb: 0xE07B39)
        let green: UIColor = UIColor(rgb: 0x2E9E6B)

        // Base plate (also the green/red validity plate on the ghost).
        let base: SCNNode = addBox(width: 3.1, height: 0.22, depth: 3.1, color: UIColor(rgb: 0x6B7680), x: 0, y: 0.11, z: 0, parent: root, uniqueMaterial: true)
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
            // CLEAR ports: green INPUT hopper at front (+Z), orange
            // OUTPUT chute at back (-Z). Belts must touch these.
            _ = addBox(width: 1.5, height: 0.85, depth: 0.7, color: UIColor(rgb: 0x2E9E6B), x: 0, y: 0.75, z: 1.55, parent: root, emissive: true)
            let inArrow: SCNNode = addCone(topRadius: 0.03, bottomRadius: 0.34, height: 0.8, color: UIColor(rgb: 0x35C759), x: 0, y: 1.55, z: 1.95, parent: root, emissive: true)
            inArrow.eulerAngles.x = -Float.pi / 2
            _ = addBox(width: 1.5, height: 0.85, depth: 0.7, color: UIColor(rgb: 0xE07B39), x: 0, y: 0.75, z: -1.55, parent: root, emissive: true)
            let outArrow: SCNNode = addCone(topRadius: 0.03, bottomRadius: 0.34, height: 0.8, color: UIColor(rgb: 0xFF8A3D), x: 0, y: 1.55, z: -1.95, parent: root, emissive: true)
            outArrow.eulerAngles.x = Float.pi / 2

        case .storage:
            // Big Chest: wide wooden chest with a curved lid, metal
            // bands, a lock, and belt/robot ports on both sides.
            // Green port = items in, orange port = items out.
            let chestWood: UIColor = UIColor(rgb: 0x8A5A33)
            let chestDark: UIColor = UIColor(rgb: 0x65401F)
            _ = addBox(width: 3.4, height: 1.7, depth: 2.3, color: chestWood, x: 0, y: 1.05, z: 0, parent: root)
            _ = addBox(width: 3.55, height: 0.55, depth: 2.45, color: chestDark, x: 0, y: 2.15, z: 0, parent: root)
            _ = addBox(width: 3.2, height: 0.4, depth: 2.1, color: chestWood, x: 0, y: 2.6, z: 0, parent: root)
            for bandX in [-1.35, 0.0, 1.35] as [Float] {
                _ = addBox(width: 0.28, height: 2.75, depth: 2.5, color: darkSteel, x: bandX, y: 1.45, z: 0, parent: root)
            }
            _ = addBox(width: 0.62, height: 0.78, depth: 0.16, color: UIColor(rgb: 0xFFD166), x: 0, y: 1.75, z: 1.22, parent: root, emissive: true)
            _ = addSphere(radius: 0.16, color: darkSteel, x: 0, y: 1.62, z: 1.34, parent: root)
            // Side ports where conveyors connect.
            _ = addBox(width: 0.18, height: 0.95, depth: 1.25, color: UIColor(rgb: 0x2B3138), x: -1.78, y: 0.95, z: 0, parent: root)
            _ = addBox(width: 0.18, height: 0.95, depth: 1.25, color: UIColor(rgb: 0x2B3138), x: 1.78, y: 0.95, z: 0, parent: root)
            _ = addSphere(radius: 0.17, color: UIColor(rgb: 0x35C759), x: -1.9, y: 1.75, z: 0, parent: root, emissive: true)
            _ = addSphere(radius: 0.17, color: UIColor(rgb: 0xFF8A3D), x: 1.9, y: 1.75, z: 0, parent: root, emissive: true)
            // A few stored crates on top.
            _ = addBox(width: 0.7, height: 0.55, depth: 0.7, color: UIColor(rgb: 0x9A6735), x: -1.05, y: 3.05, z: 0.3, parent: root)
            _ = addBox(width: 0.55, height: 0.45, depth: 0.55, color: UIColor(rgb: 0x8B9299), x: 0.95, y: 3.0, z: -0.25, parent: root)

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
            // Big glowing arrow: items travel this way. Visible in
            // building planning so direction is never a guess.
            let beltArrow: SCNNode = addCone(topRadius: 0.03, bottomRadius: 0.55, height: 1.15, color: UIColor(rgb: 0x35C759), x: 0, y: 1.02, z: 0.95, parent: root, emissive: true)
            beltArrow.eulerAngles.x = Float.pi / 2
            _ = addBox(width: 0.34, height: 0.1, depth: 0.85, color: UIColor(rgb: 0x35C759), x: 0, y: 1.02, z: 0.15, parent: root, emissive: true)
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

        case .floor:
            _ = addBox(width: 2.05, height: 0.18, depth: 2.05, color: UIColor(rgb: 0xB07B45), x: 0, y: 0.3, z: 0, parent: root)
            for plank in -1...1 {
                _ = addBox(width: 2.05, height: 0.05, depth: 0.09, color: UIColor(rgb: 0x7A4E2A), x: 0, y: 0.41, z: Float(plank) * 0.66, parent: root)
            }

        case .wall:
            _ = addBox(width: 2.05, height: 2.6, depth: 0.35, color: UIColor(rgb: 0xC9A06B), x: 0, y: 1.5, z: 0, parent: root)
            _ = addBox(width: 2.15, height: 0.28, depth: 0.5, color: UIColor(rgb: 0x8A5A33), x: 0, y: 2.9, z: 0, parent: root)
            _ = addBox(width: 0.24, height: 2.6, depth: 0.45, color: UIColor(rgb: 0x8A5A33), x: -0.95, y: 1.5, z: 0, parent: root)
            _ = addBox(width: 0.24, height: 2.6, depth: 0.45, color: UIColor(rgb: 0x8A5A33), x: 0.95, y: 1.5, z: 0, parent: root)
            _ = addBox(width: 2.05, height: 0.22, depth: 0.42, color: UIColor(rgb: 0x8A5A33), x: 0, y: 0.45, z: 0, parent: root)

        case .windowWall:
            _ = addBox(width: 2.05, height: 0.95, depth: 0.35, color: UIColor(rgb: 0xC9A06B), x: 0, y: 0.68, z: 0, parent: root)
            _ = addBox(width: 2.05, height: 0.55, depth: 0.35, color: UIColor(rgb: 0xC9A06B), x: 0, y: 2.55, z: 0, parent: root)
            _ = addBox(width: 0.42, height: 1.2, depth: 0.35, color: UIColor(rgb: 0xC9A06B), x: -0.82, y: 1.72, z: 0, parent: root)
            _ = addBox(width: 0.42, height: 1.2, depth: 0.35, color: UIColor(rgb: 0xC9A06B), x: 0.82, y: 1.72, z: 0, parent: root)
            let glass: SCNNode = addBox(width: 1.25, height: 1.15, depth: 0.1, color: UIColor(rgb: 0xBFE8FF), x: 0, y: 1.72, z: 0, parent: root, emissive: true)
            glass.opacity = 0.55
            _ = addBox(width: 0.09, height: 1.15, depth: 0.14, color: UIColor(rgb: 0x8A5A33), x: 0, y: 1.72, z: 0, parent: root)
            _ = addBox(width: 1.25, height: 0.09, depth: 0.14, color: UIColor(rgb: 0x8A5A33), x: 0, y: 1.72, z: 0, parent: root)
            _ = addBox(width: 2.15, height: 0.28, depth: 0.5, color: UIColor(rgb: 0x8A5A33), x: 0, y: 2.95, z: 0, parent: root)

        case .door:
            _ = addBox(width: 0.32, height: 2.75, depth: 0.45, color: UIColor(rgb: 0x8A5A33), x: -0.88, y: 1.55, z: 0, parent: root)
            _ = addBox(width: 0.32, height: 2.75, depth: 0.45, color: UIColor(rgb: 0x8A5A33), x: 0.88, y: 1.55, z: 0, parent: root)
            _ = addBox(width: 2.1, height: 0.38, depth: 0.5, color: UIColor(rgb: 0x8A5A33), x: 0, y: 3.0, z: 0, parent: root)
            // Door panel swung open so the doorway is walkable.
            let doorPanel: SCNNode = SCNNode()
            doorPanel.position = SCNVector3(x: -0.72, y: 0, z: 0)
            doorPanel.eulerAngles.y = -1.15
            _ = addBox(width: 1.35, height: 2.45, depth: 0.14, color: UIColor(rgb: 0xA66A35), x: 0.68, y: 1.42, z: 0, parent: doorPanel)
            _ = addBox(width: 1.35, height: 0.24, depth: 0.2, color: UIColor(rgb: 0x65401F), x: 0.68, y: 2.25, z: 0, parent: doorPanel)
            _ = addBox(width: 1.35, height: 0.24, depth: 0.2, color: UIColor(rgb: 0x65401F), x: 0.68, y: 0.62, z: 0, parent: doorPanel)
            _ = addSphere(radius: 0.11, color: UIColor(rgb: 0xFFD166), x: 1.22, y: 1.42, z: 0.14, parent: doorPanel, emissive: true)
            root.addChildNode(doorPanel)

        case .roof:
            // Two sloped slabs meeting at a ridge, high enough to walk under.
            let leftSlab: SCNNode = addBox(width: 1.55, height: 0.16, depth: 2.35, color: UIColor(rgb: 0xB5502E), x: -0.62, y: 3.45, z: 0, parent: root)
            leftSlab.eulerAngles.z = 0.62
            let rightSlab: SCNNode = addBox(width: 1.55, height: 0.16, depth: 2.35, color: UIColor(rgb: 0xA64728), x: 0.62, y: 3.45, z: 0, parent: root)
            rightSlab.eulerAngles.z = -0.62
            _ = addBox(width: 0.3, height: 0.24, depth: 2.4, color: UIColor(rgb: 0x7A3320), x: 0, y: 3.92, z: 0, parent: root)
            _ = addBox(width: 0.18, height: 0.7, depth: 0.18, color: UIColor(rgb: 0x8A5A33), x: -0.95, y: 2.75, z: -0.95, parent: root)
            _ = addBox(width: 0.18, height: 0.7, depth: 0.18, color: UIColor(rgb: 0x8A5A33), x: 0.95, y: 2.75, z: -0.95, parent: root)
            _ = addBox(width: 0.18, height: 0.7, depth: 0.18, color: UIColor(rgb: 0x8A5A33), x: -0.95, y: 2.75, z: 0.95, parent: root)
            _ = addBox(width: 0.18, height: 0.7, depth: 0.18, color: UIColor(rgb: 0x8A5A33), x: 0.95, y: 2.75, z: 0.95, parent: root)

        case .fence:
            for postX in [-0.9, 0.0, 0.9] as [Float] {
                _ = addBox(width: 0.2, height: 1.25, depth: 0.2, color: UIColor(rgb: 0x8A5A33), x: postX, y: 0.82, z: 0, parent: root)
                _ = addCone(topRadius: 0.02, bottomRadius: 0.17, height: 0.3, color: UIColor(rgb: 0x65401F), x: postX, y: 1.58, z: 0, parent: root)
            }
            _ = addBox(width: 2.05, height: 0.18, depth: 0.12, color: UIColor(rgb: 0xA66A35), x: 0, y: 1.18, z: 0.08, parent: root)
            _ = addBox(width: 2.05, height: 0.18, depth: 0.12, color: UIColor(rgb: 0xA66A35), x: 0, y: 0.62, z: 0.08, parent: root)

        case .generator:
            _ = addBox(width: 2.5, height: 2.0, depth: 2.2, color: UIColor(rgb: 0x39434D), x: 0, y: 1.2, z: 0, parent: root)
            _ = addCylinder(radius: 0.36, height: 2.0, color: darkSteel, x: -0.75, y: 3.1, z: -0.6, parent: root)
            let genFire: SCNNode = addBox(width: 1.0, height: 1.0, depth: 0.14, color: UIColor(rgb: 0xFF8A3D), x: 0.45, y: 1.05, z: 1.12, parent: root, emissive: true)
            genFire.name = "moving"
            _ = addSphere(radius: 0.3, color: UIColor(rgb: 0xFFE08A), x: 0, y: 2.65, z: 0.4, parent: root, emissive: true)
            // Green coal INPUT hopper at front.
            _ = addBox(width: 1.5, height: 0.85, depth: 0.7, color: UIColor(rgb: 0x2E9E6B), x: 0, y: 0.75, z: 1.6, parent: root, emissive: true)
            _ = addBox(width: 0.9, height: 0.5, depth: 0.5, color: UIColor(rgb: 0x2B2B30), x: 0, y: 1.3, z: 1.6, parent: root)
        case .chargingStation:
            _ = addBox(width: 2.2, height: 0.3, depth: 2.2, color: darkSteel, x: 0, y: 0.35, z: 0, parent: root)
            _ = addBox(width: 0.35, height: 2.6, depth: 0.35, color: steel, x: -0.9, y: 1.5, z: -0.9, parent: root)
            _ = addBox(width: 0.35, height: 2.6, depth: 0.35, color: steel, x: 0.9, y: 1.5, z: -0.9, parent: root)
            _ = addBox(width: 2.15, height: 0.35, depth: 0.4, color: UIColor(rgb: 0x2456A6), x: 0, y: 2.9, z: -0.9, parent: root)
            let chargeLight: SCNNode = addSphere(radius: 0.26, color: UIColor(rgb: 0x35C759), x: 0, y: 2.45, z: -0.85, parent: root, emissive: true)
            chargeLight.name = "moving"
            _ = addBox(width: 0.18, height: 1.1, depth: 0.18, color: UIColor(rgb: 0xFFE08A), x: 0, y: 1.5, z: -0.68, parent: root, emissive: true)
        case .repeater:
            _ = addCylinder(radius: 0.16, height: 3.0, color: UIColor(rgb: 0x8A5A33), x: 0, y: 1.7, z: 0, parent: root)
            _ = addBox(width: 1.5, height: 0.18, depth: 0.18, color: UIColor(rgb: 0x65401F), x: 0, y: 2.85, z: 0, parent: root)
            let repLight: SCNNode = addSphere(radius: 0.24, color: UIColor(rgb: 0x63E6BE), x: 0, y: 3.35, z: 0, parent: root, emissive: true)
            repLight.name = "moving"
            _ = addSphere(radius: 0.13, color: UIColor(rgb: 0xFFE08A), x: -0.65, y: 2.85, z: 0, parent: root, emissive: true)
            _ = addSphere(radius: 0.13, color: UIColor(rgb: 0xFFE08A), x: 0.65, y: 2.85, z: 0, parent: root, emissive: true)
        case .bed:
            _ = addBox(width: 1.5, height: 0.45, depth: 2.1, color: UIColor(rgb: 0x8A5A33), x: 0, y: 0.45, z: 0, parent: root)
            _ = addBox(width: 1.35, height: 0.32, depth: 1.95, color: UIColor(rgb: 0xD94F6B), x: 0, y: 0.8, z: 0.05, parent: root)
            _ = addBox(width: 1.1, height: 0.28, depth: 0.55, color: UIColor(rgb: 0xFFFFFF), x: 0, y: 0.95, z: -0.68, parent: root)
            _ = addBox(width: 1.5, height: 1.0, depth: 0.2, color: UIColor(rgb: 0x65401F), x: 0, y: 0.9, z: -1.05, parent: root)
        case .lampPost:
            _ = addCylinder(radius: 0.13, height: 3.1, color: darkSteel, x: 0, y: 1.75, z: 0, parent: root)
            _ = addBox(width: 0.7, height: 0.25, depth: 0.7, color: darkSteel, x: 0, y: 0.32, z: 0, parent: root)
            let lampBall: SCNNode = addSphere(radius: 0.42, color: UIColor(rgb: 0xFFE8A3), x: 0, y: 3.55, z: 0, parent: root, emissive: true)
            lampBall.name = "moving"
            _ = addCone(topRadius: 0.05, bottomRadius: 0.62, height: 0.5, color: darkSteel, x: 0, y: 4.1, z: 0, parent: root)
            if !ghost {
                let lightNode: SCNNode = SCNNode()
                lightNode.name = "pointLight"
                lightNode.position = SCNVector3(x: 0, y: 3.55, z: 0)
                let omni: SCNLight = SCNLight()
                omni.type = .omni
                omni.color = UIColor(rgb: 0xFFD98A)
                omni.intensity = 650
                omni.attenuationStartDistance = 2
                omni.attenuationEndDistance = 16
                lightNode.light = omni
                root.addChildNode(lightNode)
            }
        case .stairs:
            for stepIndex in 0..<5 {
                _ = addBox(width: 1.9, height: 0.32, depth: 0.55, color: UIColor(rgb: 0xB07B45), x: 0, y: 0.45 + Float(stepIndex) * 0.52, z: -0.85 + Float(stepIndex) * 0.46, parent: root)
            }
            _ = addBox(width: 0.16, height: 0.16, depth: 2.6, color: UIColor(rgb: 0x8A5A33), x: -0.95, y: 1.9, z: 0, parent: root)
            _ = addBox(width: 0.16, height: 0.16, depth: 2.6, color: UIColor(rgb: 0x8A5A33), x: 0.95, y: 1.9, z: 0, parent: root)
        case .stoneWall:
            _ = addBox(width: 2.05, height: 2.7, depth: 0.45, color: UIColor(rgb: 0x8B9299), x: 0, y: 1.55, z: 0, parent: root)
            _ = addBox(width: 2.2, height: 0.35, depth: 0.6, color: UIColor(rgb: 0x6E767E), x: 0, y: 3.05, z: 0, parent: root)
            for brickRow in 0..<4 {
                _ = addBox(width: 2.05, height: 0.08, depth: 0.5, color: UIColor(rgb: 0x6E767E), x: 0, y: 0.7 + Float(brickRow) * 0.62, z: 0, parent: root)
            }
        case .stoneFloor:
            _ = addBox(width: 2.05, height: 0.2, depth: 2.05, color: UIColor(rgb: 0x9AA0A3), x: 0, y: 0.3, z: 0, parent: root)
            _ = addBox(width: 2.05, height: 0.06, depth: 0.1, color: UIColor(rgb: 0x6E767E), x: 0, y: 0.42, z: 0, parent: root)
            _ = addBox(width: 0.1, height: 0.06, depth: 2.05, color: UIColor(rgb: 0x6E767E), x: 0, y: 0.42, z: 0, parent: root)

        case .campfire, .stove, .sawmill, .crusher, .sprinkler, .beehive,
             .researchTable, .cavePortal, .rail, .trainStation, .trainCart, .gearCrafter, .battery:
            makeNewMachineVisual(kind: kind, root: root, ghost: ghost)

        case .robot, .fighterRobot:
            let robotVisual: SCNNode = makeRobotVisual(accentColor: kind == .fighterRobot ? UIColor(rgb: 0xC0392B) : green, fighter: kind == .fighterRobot)
            robotVisual.position = SCNVector3(x: 0, y: 0.22, z: 0)
            root.addChildNode(robotVisual)
        }

        if kind.isExtractor {
            // Glowing arrow on the ground: this side must face the resource.
            let arrow: SCNNode = addCone(topRadius: 0.04, bottomRadius: 0.42, height: 1.1, color: UIColor(rgb: 0xFFD166), x: 0, y: 0.32, z: 2.15, parent: root, emissive: true)
            arrow.eulerAngles.x = Float.pi / 2
        }
        if kind.isExtractor || kind == .refinery {
            // Output crate at the back: fills up until a belt takes the
            // items to a chest, or you collect them by hand.
            let crate: SCNNode = addBox(width: 1.0, height: 1.0, depth: 1.0, color: UIColor(rgb: 0xB07A3F), x: 1.15, y: 0.72, z: -1.15, parent: root, uniqueMaterial: true)
            crate.name = "bufferCrate"
            crate.scale = SCNVector3(x: 0.01, y: 0.01, z: 0.01)
            crate.isHidden = true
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
