import Foundation
public class UIColor: CustomStringConvertible {
    public var description: String { "color" }
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
    public init(white: CGFloat, alpha: CGFloat) {}
    public init(hue: CGFloat, saturation: CGFloat, brightness: CGFloat, alpha: CGFloat) {}
    public func getHue(_ hue: UnsafeMutablePointer<CGFloat>?,
                       saturation: UnsafeMutablePointer<CGFloat>?,
                       brightness: UnsafeMutablePointer<CGFloat>?,
                       alpha: UnsafeMutablePointer<CGFloat>?) -> Bool { true }
    public static var black: UIColor { UIColor(white: 0, alpha: 1) }
    public static var white: UIColor { UIColor(white: 1, alpha: 1) }
    public static var clear: UIColor { UIColor(white: 0, alpha: 0) }
}
public class UIImpactFeedbackGenerator {
    public enum FeedbackStyle { case light, medium, heavy }
    public init(style: FeedbackStyle) {}
    public func impactOccurred() {}
}
