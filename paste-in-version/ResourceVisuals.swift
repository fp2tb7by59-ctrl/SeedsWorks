import Foundation
import SceneKit
import UIKit

// Resource and tree visuals, split from ChunkGen.swift for build speed.

extension GameModel {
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
            if roll < 0.88 { return .iron }
            if roll < 0.95 { return .coal }
            return .copper
        case 2: // desert
            if roll < 0.16 { return .tree }
            if roll < 0.52 { return .stone }
            if roll < 0.68 { return .copper }
            if roll < 0.82 { return .coal }
            if roll < 0.90 { return .gold }
            return .iron
        case 3: // rocky
            if roll < 0.14 { return .tree }
            if roll < 0.55 { return .stone }
            if roll < 0.76 { return .iron }
            if roll < 0.88 { return .gold }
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
        case .coal:
            addRockCluster(parent: root, baseColor: UIColor(rgb: 0x3A3A40), fleckColor: UIColor(rgb: 0x101014), rng: &rng)
        case .gold:
            addRockCluster(parent: root, baseColor: UIColor(rgb: 0x7A6A4F), fleckColor: UIColor(rgb: 0xFFD700), rng: &rng)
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
        if species < 0.32 {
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
        } else if species < 0.58 {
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
        } else if species < 0.70 {
            // Birch: white trunk with dark marks, light airy canopy.
            _ = addCylinder(radius: 0.26, height: 3.4, color: UIColor(rgb: 0xEDE6DA), x: 0, y: 1.7, z: 0, parent: root)
            for markIndex in 0..<4 {
                let markY: Float = 0.7 + Float(markIndex) * 0.75
                _ = addBox(width: 0.3, height: 0.11, depth: 0.06, color: UIColor(rgb: 0x3A3630), x: 0, y: markY, z: 0.25, parent: root)
            }
            _ = addSphere(radius: 1.35, color: UIColor(rgb: 0x6FBF5E), x: 0, y: 4.5, z: 0, parent: root)
            _ = addSphere(radius: 0.95, color: UIColor(rgb: 0x82CC6E), x: 0.95, y: 3.95, z: 0.4, parent: root)
            _ = addSphere(radius: 0.85, color: UIColor(rgb: 0x5DAE52), x: -0.9, y: 4.1, z: -0.35, parent: root)
        } else if species < 0.80 {
            // Apple tree: round canopy full of red apples, great for seeds.
            _ = addCone(topRadius: 0.3, bottomRadius: 0.5, height: 2.2, color: UIColor(rgb: 0x6B4226), x: 0, y: 1.1, z: 0, parent: root)
            _ = addSphere(radius: 1.6, color: UIColor(rgb: 0x3F9142), x: 0, y: 3.8, z: 0, parent: root)
            _ = addSphere(radius: 1.0, color: UIColor(rgb: 0x4CA653), x: 1.1, y: 3.2, z: 0.4, parent: root)
            for appleIndex in 0..<7 {
                let angle: Float = Float(appleIndex) / 7 * Float.pi * 2
                _ = addSphere(radius: 0.18, color: UIColor(rgb: 0xE23B3B), x: sinf(angle) * 1.45, y: 3.4 + Float(appleIndex % 3) * 0.45, z: cosf(angle) * 1.45, parent: root, emissive: true)
            }
        } else if species < 0.90 {
            // Palm: curved trunk with big fronds and coconuts.
            let trunk: SCNNode = addCylinder(radius: 0.24, height: 4.2, color: UIColor(rgb: 0x9A7B4F), x: 0.35, y: 2.1, z: 0, parent: root)
            trunk.eulerAngles.z = -0.16
            for frondIndex in 0..<6 {
                let angle: Float = Float(frondIndex) / 6 * Float.pi * 2
                let frond: SCNNode = addBox(width: 0.34, height: 0.07, depth: 2.3, color: UIColor(rgb: 0x3FA34D), x: 0.7 + sinf(angle) * 1.0, y: 4.45, z: cosf(angle) * 1.0, parent: root)
                frond.eulerAngles.y = angle
                frond.eulerAngles.x = 0.42
            }
            _ = addSphere(radius: 0.24, color: UIColor(rgb: 0x6B4A2A), x: 0.55, y: 4.05, z: 0.25, parent: root)
            _ = addSphere(radius: 0.24, color: UIColor(rgb: 0x6B4A2A), x: 0.9, y: 4.0, z: -0.2, parent: root)
        } else if species < 0.96 {
            // Giant sequoia: huge trunk, high layered canopy.
            _ = addCone(topRadius: 0.55, bottomRadius: 1.0, height: 5.5, color: UIColor(rgb: 0x7A4A30), x: 0, y: 2.75, z: 0, parent: root)
            _ = addCone(topRadius: 0.4, bottomRadius: 2.1, height: 3.0, color: UIColor(rgb: 0x256B3C), x: 0, y: 6.2, z: 0, parent: root)
            _ = addCone(topRadius: 0.3, bottomRadius: 1.6, height: 2.6, color: UIColor(rgb: 0x2E7D46), x: 0, y: 7.9, z: 0, parent: root)
            _ = addCone(topRadius: 0.05, bottomRadius: 1.0, height: 2.2, color: UIColor(rgb: 0x379452), x: 0, y: 9.4, z: 0, parent: root)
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
