import SwiftUI
import Foundation

// Settings panel, opened from the menu and the pause screen.
// Settings save immediately and survive between sessions.

struct SettingsView: View {
    @ObservedObject var model: GameModel
    @State private var confirmingDeleteSave: Bool = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { model.showSettings = false }

            VStack(spacing: 14) {
                HStack {
                    Text("⚙️ Settings")
                        .font(.system(size: 24, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: { model.showSettings = false }) {
                        Text("✕")
                            .font(.system(size: 19, weight: .heavy))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.red.opacity(0.85))
                            .overlay(Rectangle().stroke(Color.white.opacity(0.6), lineWidth: 2))
                    }
                }

                sliderRow(
                    title: "🎥 Camera sensitivity",
                    valueText: String(format: "%.1f×", model.lookSensitivity),
                    value: $model.lookSensitivity,
                    range: 0.4...2.2
                )
                sliderRow(
                    title: "🔭 Camera distance",
                    valueText: "\(Int(model.settingsCameraDistance)) m",
                    value: $model.settingsCameraDistance,
                    range: 10...24
                )

                toggleRow(title: "🙃 Invert camera up/down", isOn: $model.invertLook)
                toggleRow(title: "➕ Show crosshair", isOn: $model.showCrosshair)
                toggleRow(title: "🌤️ Shadows", isOn: $model.shadowsOn)
                toggleRow(title: "✨ High quality (60 fps + smoothing)", isOn: $model.qualityHigh)

                Text("Turn shadows or high quality off if the game feels slow.")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)

                HStack(spacing: 10) {
                    Button(action: { model.resetSettings() }) {
                        Text("↩️ Reset settings")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                            .background(Color.gray.opacity(0.9))
                            .overlay(Rectangle().stroke(Color.white.opacity(0.6), lineWidth: 2))
                    }
                    Button(action: {
                        if confirmingDeleteSave {
                            model.deleteSave()
                            confirmingDeleteSave = false
                        } else {
                            confirmingDeleteSave = true
                        }
                    }) {
                        Text(confirmingDeleteSave ? "⚠️ Tap again to delete save" : "🗑️ Delete saved world")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                            .background(Color.red.opacity(0.85))
                            .overlay(Rectangle().stroke(Color.white.opacity(0.6), lineWidth: 2))
                    }
                }
            }
            .padding(20)
            .frame(width: 560)
            .background(Color(red: 0.16, green: 0.16, blue: 0.16).opacity(0.97))
            .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
        }
    }

    private func sliderRow(title: String, valueText: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                Spacer()
                Text(valueText)
                    .font(.system(size: 15, weight: .heavy, design: .monospaced))
                    .foregroundColor(.yellow)
            }
            Slider(value: value, in: range, step: 0.1) { editing in
                if !editing {
                    model.saveSettings()
                }
            }
            .accentColor(.green)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.08))
        .overlay(Rectangle().stroke(Color.white.opacity(0.35), lineWidth: 2))
    }

    private func toggleRow(title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .onChange(of: isOn.wrappedValue) { _, _ in
                    model.saveSettings()
                }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.08))
        .overlay(Rectangle().stroke(Color.white.opacity(0.35), lineWidth: 2))
    }
}

extension GameModel {

    // MARK: Settings

    func loadSettings() {
        let defaults: UserDefaults = UserDefaults.standard
        if defaults.object(forKey: "SeedWorksLookSensitivity") != nil {
            lookSensitivity = defaults.double(forKey: "SeedWorksLookSensitivity")
        }
        invertLook = defaults.bool(forKey: "SeedWorksInvertLook")
        if defaults.object(forKey: "SeedWorksCameraDistance") != nil {
            settingsCameraDistance = defaults.double(forKey: "SeedWorksCameraDistance")
        }
        if defaults.object(forKey: "SeedWorksShadows") != nil {
            shadowsOn = defaults.bool(forKey: "SeedWorksShadows")
        }
        if defaults.object(forKey: "SeedWorksQualityHigh") != nil {
            qualityHigh = defaults.bool(forKey: "SeedWorksQualityHigh")
        }
        if defaults.object(forKey: "SeedWorksCrosshair") != nil {
            showCrosshair = defaults.bool(forKey: "SeedWorksCrosshair")
        }
        cameraDistance = Float(settingsCameraDistance)
    }

    func saveSettings() {
        let defaults: UserDefaults = UserDefaults.standard
        defaults.set(lookSensitivity, forKey: "SeedWorksLookSensitivity")
        defaults.set(invertLook, forKey: "SeedWorksInvertLook")
        defaults.set(settingsCameraDistance, forKey: "SeedWorksCameraDistance")
        defaults.set(shadowsOn, forKey: "SeedWorksShadows")
        defaults.set(qualityHigh, forKey: "SeedWorksQualityHigh")
        defaults.set(showCrosshair, forKey: "SeedWorksCrosshair")
        applySettings()
    }

    func applySettings() {
        cameraDistance = Float(settingsCameraDistance)
        if let light = sunNode.light {
            light.castsShadow = shadowsOn
        }
    }

    func resetSettings() {
        lookSensitivity = 1.0
        invertLook = false
        settingsCameraDistance = 15
        shadowsOn = true
        qualityHigh = true
        showCrosshair = true
        saveSettings()
    }

    func deleteSave() {
        UserDefaults.standard.removeObject(forKey: activeSaveKey)
        hasSave = false
        // Stop autosave/pause-save from resurrecting the deleted world
        // until a new world is explicitly started.
        saveDeleted = true
        showMessage("🗑️ Saved world deleted.")
    }
}
