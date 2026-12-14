import Foundation
import UIKit
public struct SCNVector3 { public var x: Float; public var y: Float; public var z: Float
    public init(x: Float, y: Float, z: Float) { self.x=x; self.y=y; self.z=z } }
public class SCNMaterialProperty { public var contents: Any?; public var intensity: CGFloat = 1 }
public class SCNMaterial { public init() {}
    public var diffuse = SCNMaterialProperty(); public var emission = SCNMaterialProperty(); public var specular = SCNMaterialProperty(); public var shininess: CGFloat = 0
    public var lightingModel: LightingModel = .blinn
    public enum LightingModel { case blinn, constant } }
public class SCNGeometry { public var materials: [SCNMaterial] = [] }
public class SCNBox: SCNGeometry { public init(width: CGFloat, height: CGFloat, length: CGFloat, chamferRadius: CGFloat) { super.init() } }
public class SCNCylinder: SCNGeometry { public init(radius: CGFloat, height: CGFloat) { super.init() } }
public class SCNSphere: SCNGeometry { public var segmentCount: Int = 0; public init(radius: CGFloat) { super.init() } }
public class SCNCone: SCNGeometry { public init(topRadius: CGFloat, bottomRadius: CGFloat, height: CGFloat) { super.init() } }
public class SCNPlane: SCNGeometry { public init(width: CGFloat, height: CGFloat) { super.init() } }
public class SCNCamera { public init() {}; public var fieldOfView: CGFloat = 0; public var zNear: Double = 0; public var zFar: Double = 0 }
public class SCNLight { public init() {}
    public enum LightType { case directional, ambient, omni }
    public var type: LightType = .omni; public var intensity: CGFloat = 0
    public var color: Any?; public var castsShadow = false; public var shadowRadius: CGFloat = 0
    public var attenuationStartDistance: CGFloat = 0; public var attenuationEndDistance: CGFloat = 0 }
public class SCNNode {
    public init() {}
    public init(geometry: SCNGeometry?) { self.geometry = geometry }
    public var geometry: SCNGeometry?
    public var camera: SCNCamera?
    public var light: SCNLight?
    public var position = SCNVector3(x:0,y:0,z:0)
    public var eulerAngles = SCNVector3(x:0,y:0,z:0)
    public var scale = SCNVector3(x:1,y:1,z:1)
    public var opacity: CGFloat = 1
    public var name: String?
    public var isHidden = false
    public var castsShadow = true
    public func addChildNode(_ n: SCNNode) {}
    public func removeFromParentNode() {}
    public func childNode(withName: String, recursively: Bool) -> SCNNode? { nil }
    public var childNodes: [SCNNode] { [] }
    public var parent: SCNNode? { nil }
    public func removeAllActions() {}
    public func runAction(_ a: SCNAction) {}
    public func look(at: SCNVector3, up: SCNVector3, localFront: SCNVector3) {}
}
public class SCNScene { public init() {}; public var rootNode = SCNNode()
    public var background = SCNMaterialProperty(); public var fogColor: Any?
    public var fogStartDistance: CGFloat = 0; public var fogEndDistance: CGFloat = 0; public var fogDensityExponent: CGFloat = 0 }
public class SCNAction {
    public static func scale(to: CGFloat, duration: TimeInterval) -> SCNAction { SCNAction() }
    public static func sequence(_ a: [SCNAction]) -> SCNAction { SCNAction() }
}
