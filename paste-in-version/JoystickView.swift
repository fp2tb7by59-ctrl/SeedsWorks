import SwiftUI

// MARK: - Joystick

struct JoystickView: View {
    let onChange: (Float, Float) -> Void
    @State private var offset: CGSize = .zero
    @State private var active: Bool = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26)
                .fill(Color.black.opacity(active ? 0.42 : 0.3))
                .frame(width: 154, height: 154)
            RoundedRectangle(cornerRadius: 26)
                .stroke(Color.white.opacity(0.55), lineWidth: 3)
                .frame(width: 154, height: 154)
            Rectangle()
                .fill(Color.white.opacity(0.22))
                .frame(width: 3, height: 128)
            Rectangle()
                .fill(Color.white.opacity(0.22))
                .frame(width: 128, height: 3)
            Text("▲")
                .font(.system(size: 15, weight: .heavy))
                .foregroundColor(.white.opacity(0.75))
                .offset(y: -62)
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white.opacity(active ? 0.95 : 0.82))
                .frame(width: 64, height: 64)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.black.opacity(0.35), lineWidth: 3)
                )
                .shadow(radius: 5)
                .offset(offset)
        }
        .frame(width: 154, height: 154)
        .contentShape(RoundedRectangle(cornerRadius: 26))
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

