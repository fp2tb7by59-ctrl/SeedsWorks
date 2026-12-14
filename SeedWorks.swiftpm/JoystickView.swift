import SwiftUI

// Clean control design system (v12): one glassy rounded style for
// every control, same frames/positions as before so gameplay and
// hit-testing are unchanged.
// Custom Material-inspired design: tonal dark surfaces, seed-green
// primary, large corners, elevation shadows, icon-font glyphs
// (SF Symbols) instead of emojis on every control.
enum HudStyle {
    static let panel = Color(red: 0.08, green: 0.13, blue: 0.11).opacity(0.72)
    static let panelStrong = Color(red: 0.06, green: 0.10, blue: 0.09).opacity(0.88)
    static let stroke = Color.white.opacity(0.16)
    static let accent = Color(red: 0.35, green: 0.90, blue: 0.58)
    static let onAccent = Color(red: 0.03, green: 0.16, blue: 0.09)
    static let corner: CGFloat = 20
}

extension View {
    func hudPanel(strong: Bool = false) -> some View {
        self
            .background(RoundedRectangle(cornerRadius: HudStyle.corner)
                .fill(strong ? HudStyle.panelStrong : HudStyle.panel))
            .overlay(RoundedRectangle(cornerRadius: HudStyle.corner)
                .stroke(HudStyle.stroke, lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
    }
}

// MARK: - Joystick

struct JoystickView: View {
    let onChange: (Float, Float) -> Void
    @State private var offset: CGSize = .zero
    @State private var active: Bool = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(active ? 0.38 : 0.26))
                .frame(width: 148, height: 148)
            Circle()
                .stroke(Color.white.opacity(0.35), lineWidth: 1.5)
                .frame(width: 148, height: 148)
            Circle()
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
                .frame(width: 104, height: 104)
            Image(systemName: "chevron.up")
                .font(.system(size: 12, weight: .heavy))
                .foregroundColor(.white.opacity(0.55))
                .offset(y: -62)
            Circle()
                .fill(Color.white.opacity(active ? 0.95 : 0.82))
                .frame(width: 62, height: 62)
                .overlay(Circle().stroke(Color.black.opacity(0.18), lineWidth: 1.5))
                .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
                .offset(offset)
        }
        .frame(width: 154, height: 154)
        .contentShape(Circle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    active = true
                    let radius: CGFloat = 50
                    var dx: CGFloat = value.translation.width
                    var dy: CGFloat = value.translation.height
                    let length: CGFloat = sqrt(dx * dx + dy * dy)
                    if length > radius {
                        dx = dx / length * radius
                        dy = dy / length * radius
                    }
                    offset = CGSize(width: dx, height: dy)
                    var moveX: Float = Float(dx / radius)
                    var moveY: Float = Float(-dy / radius)
                    if abs(moveX) < 0.1 { moveX = 0 }
                    if abs(moveY) < 0.1 { moveY = 0 }
                    onChange(moveX, moveY)
                }
                .onEnded { _ in
                    active = false
                    offset = .zero
                    onChange(0, 0)
                }
        )
        .onDisappear {
            offset = .zero
            onChange(0, 0)
        }
        .accessibilityLabel("Movement joystick. Push fully to sprint.")
    }
}
