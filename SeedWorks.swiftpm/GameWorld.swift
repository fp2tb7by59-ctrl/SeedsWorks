import Foundation
import SceneKit
import UIKit

extension GameModel {

    // MARK: Scene setup

    func setupScene() {
        for child in scene.rootNode.childNodes {
            child.removeFromParentNode()
        }
        scene.background.contents = UIColor(rgb: 0x87BFE0)
        scene.fogColor = UIColor(rgb: 0xA8CCE4)
        scene.fogStartDistance = 55
        scene.fogEndDistance = 175
        scene.fogDensityExponent = 1

        // NEVER replace the camera node. The SCNView's pointOfView keeps
        // pointing at the node it was first given, and SwiftUI may skip
        // updateUIView when GameSceneView's inputs look unchanged, so a
        // fresh camera node would move while the screen kept looking
        // through the old, removed one (player moves, camera does not).
        // Reuse the same node for the life of the game; only its camera
        // component is created once, on first setup.
        if cameraNode.camera == nil {
            let camera: SCNCamera = SCNCamera()
            camera.fieldOfView = 55
            camera.zNear = 0.1
            camera.zFar = 260
            cameraNode.camera = camera
        }
        scene.rootNode.addChildNode(cameraNode)

        sunNode = SCNNode()
        let sun: SCNLight = SCNLight()
        sun.type = .directional
        sun.intensity = 1250
        sun.color = UIColor(rgb: 0xFFF2D8)
        sun.castsShadow = true
        sun.shadowRadius = 2.5
        sunNode.light = sun
        sunNode.position = SCNVector3(x: 35, y: 55, z: 20)
        sunNode.look(at: SCNVector3(x: 0, y: 0, z: 0), up: SCNVector3(x: 0, y: 1, z: 0), localFront: SCNVector3(x: 0, y: 0, z: -1))
        scene.rootNode.addChildNode(sunNode)

        let ambientNode: SCNNode = SCNNode()
        self.ambientNode = ambientNode
        let ambient: SCNLight = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 265
        ambient.color = UIColor(rgb: 0xDCEFFF)
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        makeCore()
        // Protective sphere: enemies cannot hurt you or your machines
        // inside it. Outside it, they can attack both.
        let dome: SCNNode = addSphere(radius: sphereRadius, color: UIColor(rgb: 0x63E6BE), x: 0, y: 0, z: 0, parent: scene.rootNode, emissive: true)
        dome.opacity = 0.07
        dome.castsShadow = false
        sphereDomeNode = dome
        let ring: SCNNode = addCylinder(radius: sphereRadius, height: 0.12, color: UIColor(rgb: 0x63E6BE), x: 0, y: 0.06, z: 0, parent: scene.rootNode, emissive: true)
        ring.opacity = 0.18
        ring.castsShadow = false
        sphereRingNode = ring
        applyCoreVisual()
        makePlayer()
        makeBackdrop()
        makeSkyBodies()
        makeRain()
        applySky()
        applySettings()
        // Force SwiftUI to refresh the SCNView so it picks up the new
        // camera node (pointOfView) after a world rebuild.
        sceneVersion += 1
    }

    // Distant mountains and clouds that travel with the player, so the
    // horizon never looks empty or flat.
    func makeBackdrop() {
        backdropNode = SCNNode()
        let mountainColors: [UIColor] = [UIColor(rgb: 0x7E93A8), UIColor(rgb: 0x8FA6B8), UIColor(rgb: 0x6E87A0)]
        for index in 0..<14 {
            let angle: Float = Float(index) / 14 * Float.pi * 2
            let radius: Float = 165 + Float(index % 3) * 22
            let height: Float = 34 + Float(index % 4) * 9
            let mountain: SCNNode = addCone(topRadius: 2.5, bottomRadius: 30, height: height, color: mountainColors[index % 3], x: sinf(angle) * radius, y: height / 2 - 2, z: cosf(angle) * radius, parent: backdropNode)
            mountain.castsShadow = false
            let snow: SCNNode = addCone(topRadius: 0.6, bottomRadius: 8.5, height: height * 0.34, color: UIColor(rgb: 0xF4F8FB), x: sinf(angle) * radius, y: height - height * 0.17 - 2, z: cosf(angle) * radius, parent: backdropNode)
            snow.castsShadow = false
        }
        for index in 0..<9 {
            let cloud: SCNNode = SCNNode()
            let angle: Float = Float(index) / 9 * Float.pi * 2 + 0.4
            let radius: Float = 70 + Float(index % 3) * 35
            cloud.position = SCNVector3(x: sinf(angle) * radius, y: 38 + Float(index % 3) * 6, z: cosf(angle) * radius)
            let puffColor: UIColor = UIColor(white: 1.0, alpha: 0.92)
            let main: SCNNode = addSphere(radius: 5.5, color: puffColor, x: 0, y: 0, z: 0, parent: cloud)
            main.scale = SCNVector3(x: 1.5, y: 0.42, z: 1.0)
            main.castsShadow = false
            let side: SCNNode = addSphere(radius: 3.8, color: puffColor, x: 5.5, y: 0.6, z: 1.2, parent: cloud)
            side.scale = SCNVector3(x: 1.3, y: 0.45, z: 1.0)
            side.castsShadow = false
            let sideTwo: SCNNode = addSphere(radius: 3.2, color: puffColor, x: -5.2, y: 0.4, z: -1.0, parent: cloud)
            sideTwo.scale = SCNVector3(x: 1.25, y: 0.45, z: 1.0)
            sideTwo.castsShadow = false
            backdropNode.addChildNode(cloud)
        }
        scene.rootNode.addChildNode(backdropNode)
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
        _ = addBox(width: 0.42, height: 0.09, depth: 0.68, color: UIColor(rgb: 0x17110C), x: 0, y: -0.95, z: 0.09, parent: leftLeg)
        _ = addBox(width: 0.38, height: 0.3, depth: 0.08, color: UIColor(rgb: 0x24384A), x: 0, y: -0.42, z: 0.22, parent: leftLeg)
        playerNode.addChildNode(leftLeg)
        playerLeftLeg = leftLeg

        let rightLeg: SCNNode = SCNNode()
        rightLeg.position = SCNVector3(x: 0.24, y: 0.92, z: 0)
        _ = addBox(width: 0.36, height: 0.78, depth: 0.4, color: pants, x: 0, y: -0.39, z: 0, parent: rightLeg)
        _ = addBox(width: 0.4, height: 0.2, depth: 0.64, color: boots, x: 0, y: -0.83, z: 0.09, parent: rightLeg)
        _ = addBox(width: 0.42, height: 0.09, depth: 0.68, color: UIColor(rgb: 0x17110C), x: 0, y: -0.95, z: 0.09, parent: rightLeg)
        _ = addBox(width: 0.38, height: 0.3, depth: 0.08, color: UIColor(rgb: 0x24384A), x: 0, y: -0.42, z: 0.22, parent: rightLeg)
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
        // Reflective jacket stripe, belt pouches and a teal scarf.
        _ = addBox(width: 1.0, height: 0.13, depth: 0.58, color: UIColor(rgb: 0xFFE08A), x: 0, y: 1.62, z: 0, parent: playerNode, emissive: true)
        _ = addBox(width: 0.26, height: 0.3, depth: 0.16, color: UIColor(rgb: 0x8A5A33), x: -0.56, y: 0.92, z: 0.12, parent: playerNode)
        _ = addBox(width: 0.26, height: 0.3, depth: 0.16, color: UIColor(rgb: 0x8A5A33), x: 0.56, y: 0.92, z: 0.12, parent: playerNode)
        _ = addCylinder(radius: 0.42, height: 0.24, color: UIColor(rgb: 0x1F8A9E), x: 0, y: 2.06, z: 0, parent: playerNode)
        let scarfTail: SCNNode = addBox(width: 0.3, height: 0.72, depth: 0.09, color: UIColor(rgb: 0x1F8A9E), x: 0.22, y: 1.72, z: -0.36, parent: playerNode)
        scarfTail.eulerAngles.x = 0.22

        // Backpack with tanks, straps and a glowing core light.
        _ = addBox(width: 0.82, height: 1.0, depth: 0.36, color: UIColor(rgb: 0x2E9E6B), x: 0, y: 1.48, z: -0.48, parent: playerNode)
        _ = addBox(width: 0.86, height: 0.24, depth: 0.4, color: UIColor(rgb: 0x257A52), x: 0, y: 2.02, z: -0.48, parent: playerNode)
        _ = addCylinder(radius: 0.15, height: 0.78, color: UIColor(rgb: 0xB9C2CC), x: -0.26, y: 1.5, z: -0.72, parent: playerNode)
        _ = addCylinder(radius: 0.15, height: 0.78, color: UIColor(rgb: 0xB9C2CC), x: 0.26, y: 1.5, z: -0.72, parent: playerNode)
        _ = addSphere(radius: 0.14, color: UIColor(rgb: 0x63E6BE), x: 0, y: 1.72, z: -0.7, parent: playerNode, emissive: true)
        _ = addBox(width: 0.16, height: 0.9, depth: 0.08, color: UIColor(rgb: 0x257A52), x: -0.34, y: 1.5, z: 0.3, parent: playerNode)
        _ = addBox(width: 0.16, height: 0.9, depth: 0.08, color: UIColor(rgb: 0x257A52), x: 0.34, y: 1.5, z: 0.3, parent: playerNode)
        // Backpack pocket, bedroll and antenna with a glowing tip.
        _ = addBox(width: 0.52, height: 0.42, depth: 0.12, color: UIColor(rgb: 0x257A52), x: 0, y: 1.24, z: -0.7, parent: playerNode)
        let bedroll: SCNNode = addCylinder(radius: 0.19, height: 0.86, color: UIColor(rgb: 0xC65D3B), x: 0, y: 2.26, z: -0.48, parent: playerNode)
        bedroll.eulerAngles.z = Float.pi / 2
        _ = addCylinder(radius: 0.035, height: 0.85, color: UIColor(rgb: 0x39434D), x: 0.38, y: 2.45, z: -0.55, parent: playerNode)
        _ = addSphere(radius: 0.1, color: UIColor(rgb: 0xFF5D5D), x: 0.38, y: 2.92, z: -0.55, parent: playerNode, emissive: true)

        // Arms with shoulder pivots; right arm holds the tool.
        let leftArm: SCNNode = SCNNode()
        leftArm.position = SCNVector3(x: -0.64, y: 1.84, z: 0)
        _ = addBox(width: 0.32, height: 0.72, depth: 0.36, color: jacket, x: 0, y: -0.36, z: 0, parent: leftArm)
        _ = addBox(width: 0.3, height: 0.3, depth: 0.34, color: UIColor(rgb: 0x5B4632), x: 0, y: -0.86, z: 0, parent: leftArm)
        playerNode.addChildNode(leftArm)
        playerLeftArm = leftArm

        let rightArm: SCNNode = SCNNode()
        rightArm.position = SCNVector3(x: 0.64, y: 1.84, z: 0)
        _ = addBox(width: 0.32, height: 0.72, depth: 0.36, color: jacket, x: 0, y: -0.36, z: 0, parent: rightArm)
        _ = addBox(width: 0.3, height: 0.3, depth: 0.34, color: UIColor(rgb: 0x5B4632), x: 0, y: -0.86, z: 0.02, parent: rightArm)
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
        // Cap logo and goggles pushed up on the cap.
        _ = addBox(width: 0.2, height: 0.2, depth: 0.05, color: UIColor(rgb: 0xFFD166), x: 0, y: 0.52, z: 0.43, parent: head, emissive: true)
        _ = addBox(width: 0.66, height: 0.17, depth: 0.1, color: UIColor(rgb: 0x39434D), x: 0, y: 0.36, z: 0.42, parent: head)
        _ = addBox(width: 0.24, height: 0.13, depth: 0.06, color: UIColor(rgb: 0x8FD8F2), x: -0.17, y: 0.36, z: 0.48, parent: head, emissive: true)
        _ = addBox(width: 0.24, height: 0.13, depth: 0.06, color: UIColor(rgb: 0x8FD8F2), x: 0.17, y: 0.36, z: 0.48, parent: head, emissive: true)
        // Cheeks.
        _ = addBox(width: 0.15, height: 0.1, depth: 0.04, color: UIColor(rgb: 0xF2A488), x: -0.29, y: -0.14, z: 0.39, parent: head)
        _ = addBox(width: 0.15, height: 0.1, depth: 0.04, color: UIColor(rgb: 0xF2A488), x: 0.29, y: -0.14, z: 0.39, parent: head)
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

    func makeMaterial(color: UIColor, emissive: Bool = false, unique: Bool = false) -> SCNMaterial {
        // Shared materials: thousands of chunk primitives reuse a small
        // palette. Nodes whose material colour changes at runtime
        // (preview plate, health bars, robot cargo) ask for unique ones.
        let cacheKey: String = "\(color.description)|\(emissive)"
        if !unique, let cached = materialCache[cacheKey] {
            return cached
        }
        let material: SCNMaterial = SCNMaterial()
        material.diffuse.contents = color
        material.specular.contents = UIColor(white: 0.25, alpha: 1.0)
        material.shininess = 0.25
        if emissive {
            material.emission.contents = color
            material.emission.intensity = 0.75
        }
        if !unique {
            materialCache[cacheKey] = material
        }
        return material
    }

    @discardableResult
    func addBox(width: Float, height: Float, depth: Float, color: UIColor, x: Float, y: Float, z: Float, parent: SCNNode, emissive: Bool = false, uniqueMaterial: Bool = false) -> SCNNode {
        let geometry: SCNBox = SCNBox(width: CGFloat(width), height: CGFloat(height), length: CGFloat(depth), chamferRadius: CGFloat(min(width, min(height, depth)) * 0.06))
        geometry.materials = [makeMaterial(color: color, emissive: emissive, unique: uniqueMaterial)]
        let node: SCNNode = SCNNode(geometry: geometry)
        node.position = SCNVector3(x: x, y: y, z: z)
        if max(width, max(height, depth)) < 0.9 { node.castsShadow = false }
        parent.addChildNode(node)
        return node
    }

    @discardableResult
    func addCylinder(radius: Float, height: Float, color: UIColor, x: Float, y: Float, z: Float, parent: SCNNode, emissive: Bool = false, uniqueMaterial: Bool = false) -> SCNNode {
        let geometry: SCNCylinder = SCNCylinder(radius: CGFloat(radius), height: CGFloat(height))
        geometry.materials = [makeMaterial(color: color, emissive: emissive, unique: uniqueMaterial)]
        let node: SCNNode = SCNNode(geometry: geometry)
        if radius < 0.45 && height < 0.9 { node.castsShadow = false }
        node.position = SCNVector3(x: x, y: y, z: z)
        parent.addChildNode(node)
        return node
    }

    @discardableResult
    func addSphere(radius: Float, color: UIColor, x: Float, y: Float, z: Float, parent: SCNNode, emissive: Bool = false, uniqueMaterial: Bool = false) -> SCNNode {
        let geometry: SCNSphere = SCNSphere(radius: CGFloat(radius))
        geometry.segmentCount = 10
        geometry.materials = [makeMaterial(color: color, emissive: emissive, unique: uniqueMaterial)]
        let node: SCNNode = SCNNode(geometry: geometry)
        if radius < 0.45 { node.castsShadow = false }
        node.position = SCNVector3(x: x, y: y, z: z)
        parent.addChildNode(node)
        return node
    }

    @discardableResult
    func addCone(topRadius: Float, bottomRadius: Float, height: Float, color: UIColor, x: Float, y: Float, z: Float, parent: SCNNode, emissive: Bool = false, uniqueMaterial: Bool = false) -> SCNNode {
        let geometry: SCNCone = SCNCone(topRadius: CGFloat(topRadius), bottomRadius: CGFloat(bottomRadius), height: CGFloat(height))
        geometry.materials = [makeMaterial(color: color, emissive: emissive, unique: uniqueMaterial)]
        let node: SCNNode = SCNNode(geometry: geometry)
        node.position = SCNVector3(x: x, y: y, z: z)
        parent.addChildNode(node)
        return node
    }
}
