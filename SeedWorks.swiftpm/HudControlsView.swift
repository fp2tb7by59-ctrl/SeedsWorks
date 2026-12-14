import SwiftUI

// HUD controls: action buttons, context chips, talk, joystick.
// Split from ContentView so each expression type-checks fast.

struct HudControlsView: View {
    @ObservedObject var model: GameModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack {
    // Action buttons, bottom-right
    VStack(spacing: 10) {
        roundButton(title: "arrow.up", size: 56) { model.jump() }
        HStack(spacing: 12) {
            VStack(spacing: 4) {
                roundButton(title: "hammer.fill", size: 72) { model.harvest() }
                Text("Harvest")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .shadow(radius: 2)
            }
            VStack(spacing: 4) {
                roundButton(title: "bolt.fill", size: 84) { model.attack() }
                Text("Attack")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .shadow(radius: 2)
            }
        }
        if !model.nearbyText.isEmpty {
            Text(model.nearbyText)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .hudPanel(strong: true)
                .allowsHitTesting(false)
        }
    }
    .position(x: width - 112, y: height - 205)

    if model.selectedBuilding == nil {
        ContextButtonsView(model: model)
            .position(x: width - 112, y: height - 448)
    }

    // Talk button when a villager is near
    if let villager = model.nearestVillager(maxDistance: 5) {
        Button(action: { model.talkingVillager = villager.index }) {
            Text("💬 Talk to \(villager.name)")
                .font(.system(size: 15, weight: .heavy, design: .monospaced))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.green.opacity(0.92))
                .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 2))
        }
        .position(x: width - 112, y: height - 352)
    }

    // Joystick last = topmost control, bottom-left
    JoystickView { moveX, moveY in
        model.joystickX = moveX
        model.joystickY = moveY
    }
    .position(x: 101, y: height - 173)

        }
    }

    private func roundButton(title: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: title)
                .font(.system(size: size * 0.38, weight: .bold))
                .foregroundColor(title == "bolt.fill" ? HudStyle.onAccent : .white)
                .frame(width: size, height: size)
                .background(Circle().fill(title == "bolt.fill" ? HudStyle.accent : HudStyle.panelStrong))
                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1.5))
                .shadow(color: .black.opacity(0.3), radius: 5, y: 2)
        }
    }
}
