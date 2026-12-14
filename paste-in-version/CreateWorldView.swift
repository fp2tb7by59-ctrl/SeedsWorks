import SwiftUI

// Create-world panel with world settings (v18.1, split from the
// menu so Swift Playground can type-check each file fast).

struct CreateWorldView: View {
    @ObservedObject var model: GameModel
    var onDone: () -> Void
    @State private var worldName: String = ""
    @State private var difficulty: Int = 1
    @State private var dayMinutes: Int = 8
    @State private var weatherOn: Bool = true
    @State private var creative: Bool = false
    @State private var starterKit: Bool = false

    var body: some View {
        VStack(spacing: 14) {
            header
            nameField
            seedRow
            difficultyRow
            dayLengthRow
            toggleRow(title: "Weather & seasons", icon: "cloud.rain.fill", value: $weatherOn)
            toggleRow(title: "Starter kit (wood, stone, coal, apples)", icon: "backpack.fill", value: $starterKit)
            toggleRow(title: "Creative (free building, all eras)", icon: "wand.and.stars", value: $creative)
            createButton
        }
        .padding(18)
        .hudPanel()
        .frame(maxWidth: 560)
    }

    var header: some View {
        HStack {
            Text("New world")
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            Spacer()
            Button(action: onDone) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.white.opacity(0.8))
            }
        }
    }

    var nameField: some View {
        TextField("World name", text: $worldName)
            .foregroundColor(.black)
            .font(.system(size: 17, weight: .bold, design: .rounded))
            .padding(12)
            .background(Color.white.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    var seedRow: some View {
        HStack(spacing: 10) {
            Label("Seed", systemImage: "leaf.fill")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            TextField("12345", text: $model.seedText)
                .foregroundColor(.black)
                .keyboardType(.numberPad)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            Button(action: { model.randomSeed() }) {
                Label("Random", systemImage: "dice.fill")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background(Color.purple.opacity(0.9))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    var difficultyRow: some View {
        HStack(spacing: 10) {
            Label("Difficulty", systemImage: "shield.fill")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Spacer()
            Picker("Difficulty", selection: $difficulty) {
                Text("Peaceful").tag(0)
                Text("Normal").tag(1)
                Text("Hard").tag(2)
            }
            .pickerStyle(.segmented)
            .frame(width: 300)
        }
    }

    var dayLengthRow: some View {
        HStack(spacing: 10) {
            Label("Day length: \(dayMinutes) min", systemImage: "sun.max.fill")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Spacer()
            Stepper("", value: $dayMinutes, in: 2...30, step: 2)
                .labelsHidden()
        }
    }

    func toggleRow(title: String, icon: String, value: Binding<Bool>) -> some View {
        HStack(spacing: 10) {
            Label(title, systemImage: icon)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Spacer()
            Toggle("", isOn: value)
                .labelsHidden()
                .tint(HudStyle.accent)
        }
    }

    var createButton: some View {
        Button(action: {
            let parsed: Int = Int(model.seedText.filter { $0.isNumber }) ?? 12345
            model.createWorld(name: worldName, seed: parsed,
                              difficulty: difficulty, dayMinutes: dayMinutes,
                              weatherOn: weatherOn, creative: creative,
                              starterKit: starterKit)
            onDone()
        }) {
            Label("Create & play", systemImage: "play.fill")
                .font(.system(size: 19, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(HudStyle.accent)
                .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }
}
