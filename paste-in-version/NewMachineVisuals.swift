import Foundation
import SceneKit
import UIKit

// Visuals for v9 machines, split out to keep EntityVisuals small.

extension GameModel {

    func makeNewMachineVisual(kind: BuildingKind, root: SCNNode, ghost: Bool) {
        let steel: UIColor = UIColor(rgb: 0x4A5560)
        let darkSteel: UIColor = UIColor(rgb: 0x333C45)
        switch kind {
        case .campfire:
            for logIndex in 0..<4 {
                let angle: Float = Float(logIndex) * Float.pi / 4
                let log: SCNNode = addCylinder(radius: 0.14, height: 1.5, color: UIColor(rgb: 0x6B4226),
                                               x: sinf(angle) * 0.3, y: 0.42, z: cosf(angle) * 0.3, parent: root)
                log.eulerAngles.z = Float.pi / 2
                log.eulerAngles.y = angle
            }
            for stoneIndex in 0..<8 {
                let angle: Float = Float(stoneIndex) / 8 * Float.pi * 2
                _ = addSphere(radius: 0.3, color: UIColor(rgb: 0x8B9299),
                              x: sinf(angle) * 1.05, y: 0.35, z: cosf(angle) * 1.05, parent: root)
            }
            let flame: SCNNode = addCone(topRadius: 0.05, bottomRadius: 0.55, height: 1.5,
                                         color: UIColor(rgb: 0xFF8A3D), x: 0, y: 1.15, z: 0, parent: root, emissive: true)
            flame.name = "moving"
            _ = addCone(topRadius: 0.03, bottomRadius: 0.32, height: 1.0,
                        color: UIColor(rgb: 0xFFE08A), x: 0.15, y: 1.0, z: 0.1, parent: root, emissive: true)
            _ = addBox(width: 0.8, height: 0.45, depth: 0.8, color: darkSteel, x: 0, y: 2.0, z: 0, parent: root)
            if !ghost {
                let lightNode: SCNNode = SCNNode()
                lightNode.name = "pointLight"
                lightNode.position = SCNVector3(x: 0, y: 1.6, z: 0)
                let omni: SCNLight = SCNLight()
                omni.type = .omni
                omni.color = UIColor(rgb: 0xFFB36B)
                omni.intensity = 520
                omni.attenuationStartDistance = 2
                omni.attenuationEndDistance = 15
                lightNode.light = omni
                root.addChildNode(lightNode)
            }
        case .stove:
            _ = addBox(width: 2.0, height: 1.6, depth: 1.8, color: UIColor(rgb: 0x39434D), x: 0, y: 1.0, z: 0, parent: root)
            _ = addBox(width: 2.1, height: 0.22, depth: 1.9, color: darkSteel, x: 0, y: 1.9, z: 0, parent: root)
            let fireDoor: SCNNode = addBox(width: 0.9, height: 0.9, depth: 0.14, color: UIColor(rgb: 0xFF8A3D), x: 0, y: 0.95, z: 0.92, parent: root, emissive: true)
            fireDoor.name = "moving"
            _ = addCylinder(radius: 0.55, height: 0.5, color: steel, x: -0.45, y: 2.25, z: 0, parent: root)
            _ = addCylinder(radius: 0.62, height: 0.14, color: darkSteel, x: -0.45, y: 2.55, z: 0, parent: root)
            _ = addCylinder(radius: 0.22, height: 1.6, color: steel, x: 0.7, y: 2.7, z: -0.5, parent: root)
            _ = addSphere(radius: 0.2, color: UIColor(rgb: 0xE23B3B), x: 0.55, y: 2.15, z: 0.45, parent: root, emissive: true)
        case .sawmill:
            _ = addBox(width: 2.6, height: 0.9, depth: 1.8, color: UIColor(rgb: 0x8A5A33), x: 0, y: 0.65, z: 0, parent: root)
            _ = addBox(width: 1.8, height: 0.5, depth: 0.55, color: UIColor(rgb: 0x9A6735), x: -0.2, y: 1.35, z: 0.35, parent: root)
            let blade: SCNNode = addCylinder(radius: 0.85, height: 0.09, color: UIColor(rgb: 0xD5DCE3), x: 0.55, y: 1.55, z: -0.35, parent: root)
            blade.name = "moving"
            _ = addBox(width: 0.25, height: 1.9, depth: 0.25, color: steel, x: -1.05, y: 1.15, z: -0.7, parent: root)
            _ = addBox(width: 0.25, height: 1.9, depth: 0.25, color: steel, x: 1.05, y: 1.15, z: -0.7, parent: root)
            _ = addBox(width: 2.4, height: 0.2, depth: 1.0, color: UIColor(rgb: 0x65401F), x: 0, y: 2.2, z: -0.55, parent: root)
            // Green input / orange output like the refinery.
            _ = addBox(width: 1.4, height: 0.8, depth: 0.65, color: UIColor(rgb: 0x2E9E6B), x: 0, y: 0.7, z: 1.5, parent: root, emissive: true)
            _ = addBox(width: 1.4, height: 0.8, depth: 0.65, color: UIColor(rgb: 0xE07B39), x: 0, y: 0.7, z: -1.5, parent: root, emissive: true)
        case .crusher:
            _ = addBox(width: 2.4, height: 2.2, depth: 2.2, color: UIColor(rgb: 0x5B6670), x: 0, y: 1.3, z: 0, parent: root)
            let jaw: SCNNode = addBox(width: 1.7, height: 0.6, depth: 0.5, color: UIColor(rgb: 0xB9C2CC), x: 0, y: 2.15, z: 0.85, parent: root)
            jaw.name = "moving"
            _ = addCone(topRadius: 0.9, bottomRadius: 0.45, height: 0.9, color: darkSteel, x: 0, y: 2.85, z: 0, parent: root)
            _ = addSphere(radius: 0.42, color: UIColor(rgb: 0x8B9299), x: 0.3, y: 3.35, z: 0.1, parent: root)
            _ = addBox(width: 1.4, height: 0.8, depth: 0.65, color: UIColor(rgb: 0x2E9E6B), x: 0, y: 0.7, z: 1.55, parent: root, emissive: true)
            _ = addBox(width: 1.4, height: 0.8, depth: 0.65, color: UIColor(rgb: 0xE07B39), x: 0, y: 0.7, z: -1.55, parent: root, emissive: true)
        case .sprinkler:
            _ = addCylinder(radius: 0.16, height: 1.5, color: steel, x: 0, y: 0.95, z: 0, parent: root)
            _ = addCylinder(radius: 0.55, height: 0.45, color: UIColor(rgb: 0x3E7CB1), x: 0, y: 0.42, z: 0, parent: root)
            let head: SCNNode = addSphere(radius: 0.34, color: UIColor(rgb: 0x63E6BE), x: 0, y: 1.85, z: 0, parent: root, emissive: true)
            head.name = "moving"
            for dropIndex in 0..<6 {
                let angle: Float = Float(dropIndex) / 6 * Float.pi * 2
                _ = addSphere(radius: 0.11, color: UIColor(rgb: 0x9FD8F2),
                              x: sinf(angle) * 1.15, y: 1.45, z: cosf(angle) * 1.15, parent: root, emissive: true)
            }
        case .beehive:
            _ = addBox(width: 0.25, height: 1.1, depth: 0.25, color: UIColor(rgb: 0x65401F), x: -0.55, y: 0.55, z: -0.55, parent: root)
            _ = addBox(width: 0.25, height: 1.1, depth: 0.25, color: UIColor(rgb: 0x65401F), x: 0.55, y: 0.55, z: 0.55, parent: root)
            _ = addBox(width: 1.7, height: 0.55, depth: 1.7, color: UIColor(rgb: 0xF2B134), x: 0, y: 1.35, z: 0, parent: root)
            _ = addBox(width: 1.5, height: 0.5, depth: 1.5, color: UIColor(rgb: 0xE09A1F), x: 0, y: 1.85, z: 0, parent: root)
            _ = addBox(width: 1.3, height: 0.45, depth: 1.3, color: UIColor(rgb: 0xF2B134), x: 0, y: 2.3, z: 0, parent: root)
            _ = addCone(topRadius: 0.15, bottomRadius: 1.15, height: 0.7, color: UIColor(rgb: 0x8A5A33), x: 0, y: 2.85, z: 0, parent: root)
            _ = addBox(width: 0.55, height: 0.3, depth: 0.12, color: UIColor(rgb: 0x333C45), x: 0, y: 1.35, z: 0.87, parent: root)
            for beeIndex in 0..<3 {
                let angle: Float = Float(beeIndex) * 2.1
                let bee: SCNNode = addSphere(radius: 0.13, color: UIColor(rgb: 0xFFE08A),
                                             x: sinf(angle) * 1.25, y: 2.0 + Float(beeIndex) * 0.22,
                                             z: cosf(angle) * 1.25, parent: root, emissive: true)
                bee.name = "moving"
            }
        case .researchTable:
            _ = addBox(width: 2.2, height: 0.25, depth: 1.4, color: UIColor(rgb: 0x39434D), x: 0, y: 1.15, z: 0, parent: root)
            _ = addBox(width: 0.22, height: 1.15, depth: 0.22, color: steel, x: -0.9, y: 0.57, z: -0.5, parent: root)
            _ = addBox(width: 0.22, height: 1.15, depth: 0.22, color: steel, x: 0.9, y: 0.57, z: 0.5, parent: root)
            let screen: SCNNode = addBox(width: 1.5, height: 0.95, depth: 0.1, color: UIColor(rgb: 0x63E6BE), x: 0, y: 1.95, z: -0.45, parent: root, emissive: true)
            screen.name = "moving"
            _ = addSphere(radius: 0.28, color: UIColor(rgb: 0xB388FF), x: 0.65, y: 1.55, z: 0.3, parent: root, emissive: true)
            _ = addBox(width: 0.7, height: 0.18, depth: 0.5, color: UIColor(rgb: 0xE07B39), x: -0.55, y: 1.38, z: 0.3, parent: root)
        case .cavePortal:
            _ = addBox(width: 0.7, height: 3.6, depth: 0.7, color: UIColor(rgb: 0x3A3542), x: -1.25, y: 1.8, z: 0, parent: root)
            _ = addBox(width: 0.7, height: 3.6, depth: 0.7, color: UIColor(rgb: 0x3A3542), x: 1.25, y: 1.8, z: 0, parent: root)
            _ = addBox(width: 3.2, height: 0.7, depth: 0.8, color: UIColor(rgb: 0x3A3542), x: 0, y: 3.85, z: 0, parent: root)
            let portal: SCNNode = addBox(width: 1.9, height: 3.1, depth: 0.16, color: UIColor(rgb: 0x7C4DFF), x: 0, y: 1.75, z: 0, parent: root, emissive: true)
            portal.name = "moving"
            portal.opacity = 0.75
            _ = addSphere(radius: 0.24, color: UIColor(rgb: 0xB388FF), x: -1.25, y: 3.9, z: 0.45, parent: root, emissive: true)
            _ = addSphere(radius: 0.24, color: UIColor(rgb: 0xB388FF), x: 1.25, y: 3.9, z: 0.45, parent: root, emissive: true)
        case .rail:
            _ = addBox(width: 0.14, height: 0.14, depth: 3.4, color: UIColor(rgb: 0xB9C2CC), x: -0.55, y: 0.28, z: 0, parent: root)
            _ = addBox(width: 0.14, height: 0.14, depth: 3.4, color: UIColor(rgb: 0xB9C2CC), x: 0.55, y: 0.28, z: 0, parent: root)
            for tieIndex in 0..<5 {
                _ = addBox(width: 1.6, height: 0.12, depth: 0.34, color: UIColor(rgb: 0x65401F),
                           x: 0, y: 0.16, z: -1.4 + Float(tieIndex) * 0.7, parent: root)
            }
        case .trainStation:
            _ = addBox(width: 3.0, height: 0.35, depth: 2.4, color: UIColor(rgb: 0x5B6670), x: 0, y: 0.35, z: 0, parent: root)
            _ = addBox(width: 2.4, height: 1.7, depth: 1.8, color: UIColor(rgb: 0x8A5A33), x: 0, y: 1.35, z: -0.2, parent: root)
            _ = addCone(topRadius: 0.2, bottomRadius: 1.9, height: 0.9, color: UIColor(rgb: 0xB03A2E), x: 0, y: 2.65, z: -0.2, parent: root)
            _ = addBox(width: 1.4, height: 0.8, depth: 0.65, color: UIColor(rgb: 0x2E9E6B), x: 0, y: 0.75, z: 1.45, parent: root, emissive: true)
            _ = addCylinder(radius: 0.09, height: 2.2, color: steel, x: 1.25, y: 1.6, z: 0.9, parent: root)
            _ = addSphere(radius: 0.2, color: UIColor(rgb: 0xFFE08A), x: 1.25, y: 2.8, z: 0.9, parent: root, emissive: true)
        case .trainCart:
            _ = addBox(width: 1.7, height: 0.9, depth: 2.6, color: UIColor(rgb: 0xB03A2E), x: 0, y: 0.85, z: 0, parent: root)
            _ = addBox(width: 1.5, height: 0.7, depth: 1.1, color: UIColor(rgb: 0x39434D), x: 0, y: 1.65, z: -0.55, parent: root)
            _ = addCylinder(radius: 0.22, height: 0.8, color: darkSteel, x: 0, y: 1.7, z: 0.85, parent: root)
            for wheelX: Float in [-0.75, 0.75] {
                for wheelZ: Float in [-0.9, 0.9] {
                    let wheel: SCNNode = addCylinder(radius: 0.34, height: 0.16, color: darkSteel, x: wheelX, y: 0.34, z: wheelZ, parent: root)
                    wheel.eulerAngles.z = Float.pi / 2
                }
            }
        case .gearCrafter:
            _ = addBox(width: 2.4, height: 1.7, depth: 2.0, color: UIColor(rgb: 0x4A5560), x: 0, y: 1.05, z: 0, parent: root)
            let bigGear: SCNNode = addCylinder(radius: 0.85, height: 0.28, color: UIColor(rgb: 0xC9A227), x: -0.55, y: 2.25, z: 0, parent: root, emissive: true)
            bigGear.name = "moving"
            let smallGear: SCNNode = addCylinder(radius: 0.55, height: 0.28, color: UIColor(rgb: 0x9AA7B4), x: 0.75, y: 2.05, z: 0.2, parent: root, emissive: true)
            smallGear.name = "moving"
            for toothIndex in 0..<8 {
                let angle: Float = Float(toothIndex) / 8 * Float.pi * 2
                _ = addBox(width: 0.24, height: 0.3, depth: 0.24, color: UIColor(rgb: 0xC9A227),
                           x: -0.55 + sinf(angle) * 0.92, y: 2.25, z: cosf(angle) * 0.92, parent: root)
            }
            _ = addBox(width: 1.4, height: 0.8, depth: 0.65, color: UIColor(rgb: 0x2E9E6B), x: 0, y: 0.7, z: 1.5, parent: root, emissive: true)
            _ = addBox(width: 1.4, height: 0.8, depth: 0.65, color: UIColor(rgb: 0xE07B39), x: 0, y: 0.7, z: -1.5, parent: root, emissive: true)
        case .battery:
            // Big cell with terminals and a charge bar on the front.
            _ = addBox(width: 2.0, height: 2.2, depth: 1.5, color: UIColor(rgb: 0x2456A6), x: 0, y: 1.3, z: 0, parent: root)
            _ = addBox(width: 2.1, height: 0.28, depth: 1.6, color: darkSteel, x: 0, y: 2.52, z: 0, parent: root)
            _ = addCylinder(radius: 0.2, height: 0.45, color: UIColor(rgb: 0xE23B3B), x: -0.55, y: 2.85, z: 0, parent: root, emissive: true)
            _ = addCylinder(radius: 0.2, height: 0.45, color: UIColor(rgb: 0x333C45), x: 0.55, y: 2.85, z: 0, parent: root)
            _ = addBox(width: 1.6, height: 0.42, depth: 0.1, color: darkSteel, x: 0, y: 1.75, z: 0.78, parent: root)
            let chargeBar: SCNNode = addBox(width: 1.5, height: 0.3, depth: 0.12,
                                            color: UIColor(rgb: 0x35C759),
                                            x: 0, y: 1.75, z: 0.8, parent: root, emissive: true)
            chargeBar.name = "chargeBar"
            chargeBar.scale = SCNVector3(x: 0.02, y: 1, z: 1)
            _ = addSphere(radius: 0.22, color: UIColor(rgb: 0xFFE08A), x: 0, y: 0.95, z: 0.78, parent: root, emissive: true)
        default:
            break
        }
    }
}
