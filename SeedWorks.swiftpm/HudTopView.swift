import SwiftUI

// HUD top area: crosshair, objective, power, top buttons, message.
// Split from ContentView so each expression type-checks fast.

struct HudTopView: View {
    @ObservedObject var model: GameModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack {
    // Crosshair
    if model.showCrosshair {
        Text("+")
        .font(.system(size: 26, weight: .light, design: .monospaced))
        .foregroundColor(.white.opacity(0.85))
        .shadow(radius: 2)
            .position(x: width / 2, y: height / 2)
            .allowsHitTesting(false)
    }

    // Objective, top-left only
    Text(model.objectiveText)
        .font(.system(size: 14, weight: .bold, design: .monospaced))
        .foregroundColor(.white)
        .lineLimit(2)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frame(width: min(370, width * 0.44), alignment: .leading)
        .hudPanel()
        .position(x: 14 + min(370, width * 0.44) / 2, y: 36)
        .allowsHitTesting(false)

    // Power level bar + sphere status, under the objective
    VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 6) {
            Text("⚡ \(model.powerUsed)/\(model.powerGenerated)")
                .font(.system(size: 12, weight: .heavy, design: .monospaced))
                .foregroundColor(model.hasEnoughPower ? .yellow : .red)
            ZStack(alignment: .leading) {
                Rectangle().fill(Color.black.opacity(0.6)).frame(width: 150, height: 12)
                Rectangle()
                    .fill(model.hasEnoughPower ? Color.yellow : Color.red)
                    .frame(width: 150 * CGFloat(min(1.0, Double(model.powerUsed) / Double(max(1, model.powerGenerated)))), height: 12)
            }
            .overlay(Rectangle().stroke(Color.white.opacity(0.5), lineWidth: 1))
        }
        Text("\(model.clockText) · \(model.weatherText) · Solar \(Int(model.daylightFactor * model.weather.solarFactor * 100))% · Coins \(model.coins)")
            .font(.system(size: 11, weight: .bold, design: .monospaced))
            .foregroundColor(.white.opacity(0.9))
        Text("⭐ Core Lv \(model.coreLevel) \(model.currentEraName) · 🍗 \(Int(model.hunger))/100 · 🏆 \(model.unlockedAchievements.count)/\(model.allAchievements.count)")
            .font(.system(size: 11, weight: .bold, design: .monospaced))
            .foregroundColor(model.hunger < 25 ? .red : .white.opacity(0.85))
        Text(model.playerInsideSphere ? "🫧 Inside protective sphere - safe" : "⚠️ Outside the sphere - enemies can attack you and your machines!")
            .font(.system(size: 11, weight: .bold, design: .monospaced))
            .foregroundColor(model.playerInsideSphere ? .white.opacity(0.85) : .orange)
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 6)
    .background(Color.black.opacity(0.45))
    .position(x: 14 + min(370, width * 0.44) / 2, y: 92)
    .allowsHitTesting(false)

    // Top-right buttons: Inventory, Map, Camera, Pause
    HStack(spacing: 8) {
        squareButton(title: "backpack.fill", label: "Inventory") {
            model.showCrafting.toggle()
        }
        squareButton(title: "map.fill", label: "Map") {
            model.showMap.toggle()
        }
        squareButton(title: "video.fill", label: "Camera") {
            model.resetCamera()
        }
        squareButton(title: "pause.fill", label: "Pause") {
            model.pauseGame()
        }
    }
    .position(x: width - 14 - 128, y: 40)

    // Message
    if !model.message.isEmpty {
        Text(model.message)
            .font(.system(size: 15, weight: .bold, design: .monospaced))
            .foregroundColor(.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .frame(width: min(560, width - 240))
            .hudPanel(strong: true)
            .position(x: width / 2, y: height - 196)
            .allowsHitTesting(false)
    }

        }
    }

    private func squareButton(title: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: title)
                    .font(.system(size: 20, weight: .semibold))
                Text(label)
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
            }
            .foregroundColor(.white)
            .frame(width: 58, height: 54)
            .hudPanel()
        }
    }
}
