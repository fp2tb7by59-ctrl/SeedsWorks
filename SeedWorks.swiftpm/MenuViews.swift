import SwiftUI

// Main menu (v18): world list, create world with settings,
// delete with confirmation. Clean Material style, icon glyphs.

struct MenuOverlayView: View {
    @ObservedObject var model: GameModel
    @State private var showCreate: Bool = false
    @State private var worldName: String = ""
    @State private var difficulty: Int = 1
    @State private var dayMinutes: Int = 8
    @State private var weatherOn: Bool = true
    @State private var creative: Bool = false
    @State private var starterKit: Bool = false
    @State private var deleteCandidate: String?

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0.16, blue: 0.10),
                                    Color(red: 0.03, green: 0.07, blue: 0.05)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 4) {
                        Image(systemName: "leaf.circle.fill")
                            .font(.system(size: 46))
                            .foregroundColor(HudStyle.accent)
                        Text("SeedWorks")
                            .font(.system(size: 48, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        Text("Build conveyor factories. Grow a robot village.")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(.top, 18)

                    if showCreate {
                        createPanel
                    } else {
                        worldList
                    }

                    Button(action: { model.showSettings = true }) {
                        Label("Settings", systemImage: "gearshape.fill")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(HudStyle.panelStrong)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                    .frame(maxWidth: 560)

                    howToPlay
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .onAppear { model.loadWorldsIndex() }
    }

    var worldList: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Your worlds")
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text("\(model.worlds.count)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(HudStyle.accent)
            }
            if model.worlds.isEmpty {
                Text("No worlds yet. Create your first one!")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .padding(.vertical, 10)
            }
            ForEach(model.worlds) { world in
                worldCard(world)
            }
            Button(action: {
                model.randomSeed()
                showCreate = true
            }) {
                Label("Create new world", systemImage: "plus.circle.fill")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(HudStyle.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
            }
        }
        .padding(18)
        .hudPanel()
        .frame(maxWidth: 560)
    }

    func worldCard(_ world: WorldMeta) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: world.creative ? "wand.and.stars" : "globe.europe.africa.fill")
                    .font(.system(size: 26))
                    .foregroundColor(HudStyle.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(world.name)
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("Seed \(world.seed) · Day \(world.dayCount) · Core Lv\(world.coreLevel) · \(world.difficultyName)\(world.creative ? " · Creative" : "")")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.8))
                }
                Spacer()
            }
            if deleteCandidate == world.id {
                HStack(spacing: 10) {
                    Text("Delete forever?")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundColor(.red)
                    Spacer()
                    Button(action: { deleteCandidate = nil }) {
                        Text("Keep")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16).padding(.vertical, 9)
                            .background(HudStyle.panelStrong)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    Button(action: {
                        model.deleteWorld(world)
                        deleteCandidate = nil
                    }) {
                        Text("Delete")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16).padding(.vertical, 9)
                            .background(Color.red.opacity(0.9))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            } else {
                HStack(spacing: 10) {
                    Button(action: { model.loadWorld(world) }) {
                        Label("Play", systemImage: "play.fill")
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(Color.green.opacity(0.95))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    Button(action: { deleteCandidate = world.id }) {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16).padding(.vertical, 11)
                            .background(Color.red.opacity(0.55))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    var createPanel: some View {
        VStack(spacing: 14) {
            HStack {
                Text("New world")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Button(action: { showCreate = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white.opacity(0.8))
                }
            }
            TextField("World name", text: $worldName)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .padding(12)
                .background(Color.white.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            HStack(spacing: 10) {
                Label("Seed", systemImage: "leaf.fill")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                TextField("12345", text: $model.seedText)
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
                        .padding(.horizontal, 12).padding(.vertical, 11)
                        .background(Color.purple.opacity(0.9))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            settingRow(title: "Difficulty", icon: "shield.fill") {
                Picker("Difficulty", selection: $difficulty) {
                    Text("Peaceful").tag(0)
                    Text("Normal").tag(1)
                    Text("Hard").tag(2)
                }
                .pickerStyle(.segmented)
            }
            settingRow(title: "Day length: \(dayMinutes) min", icon: "sun.max.fill") {
                Stepper("", value: $dayMinutes, in: 2...30, step: 2)
                    .labelsHidden()
            }
            toggleRow(title: "Weather & seasons", icon: "cloud.rain.fill", value: $weatherOn)
            toggleRow(title: "Starter kit (wood, stone, coal, apples)", icon: "backpack.fill", value: $starterKit)
            toggleRow(title: "Creative (free building, all eras)", icon: "wand.and.stars", value: $creative)
            Button(action: {
                let parsed: Int = Int(model.seedText.filter { $0.isNumber }) ?? 12345
                model.createWorld(name: worldName, seed: parsed,
                                  difficulty: difficulty, dayMinutes: dayMinutes,
                                  weatherOn: weatherOn, creative: creative,
                                  starterKit: starterKit)
                showCreate = false
                worldName = ""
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
        .padding(18)
        .hudPanel()
        .frame(maxWidth: 560)
    }

    func settingRow<Content: View>(title: String, icon: String,
                                   @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 10) {
            Label(title, systemImage: icon)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Spacer()
            content()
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

    var howToPlay: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("How to play")
                .font(.system(size: 17, weight: .heavy, design: .rounded))
            Text("Left joystick moves, push fully to sprint. Drag right side to look.")
            Text("Place a Crafting Table. Most crafting happens at the table.")
            Text("Belts carry items to Core or Big Chest. Extractors must face their resource.")
            Text("Coal is MAIN power (+800). Solar is +1, hundreds needed. Batteries power far lamps, no wire.")
            Text("Upgrade the Core in the Guide to unlock eras. Villagers move in as your base grows.")
        }
        .font(.system(size: 14, weight: .medium, design: .rounded))
        .foregroundColor(.white)
        .padding(16)
        .hudPanel()
        .frame(maxWidth: 560, alignment: .leading)
    }
}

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
