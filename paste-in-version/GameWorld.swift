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
}
