import SwiftUI

struct PauseOverlayView: View {
    @ObservedObject var model: GameModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
            VStack(spacing: 14) {
                Label("Paused", systemImage: "pause.circle.fill")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text("Seed \(model.seed) · \(model.buildings.count) machines · \(model.robots.count) robots · \(model.villagers.count) villagers")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                pauseButton("Keep playing", icon: "play.fill", color: .green) { model.resumeGame() }
                pauseButton("Save now", icon: "square.and.arrow.down.fill", color: .blue) {
                    model.saveGame()
                    model.showMessage("Saved.")
                    model.resumeGame()
                }
                pauseButton("Settings", icon: "gearshape.fill", color: .purple) { model.showSettings = true }
                pauseButton("Save & main menu", icon: "house.fill", color: .gray) { model.saveAndGoToMenu() }
                Text("Your world also saves by itself every 20 seconds.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
            }
            .padding(24)
            .hudPanel()
            .frame(maxWidth: 420)
            .padding(.horizontal, 20)
        }
    }

    func pauseButton(_ title: String, icon: String, color: Color,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(color.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }
}
