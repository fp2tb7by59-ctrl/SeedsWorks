import SwiftUI

// Menu and pause overlays, split out of ContentView.swift so each file
// builds within Swift Playground's 30-second thunk limit.

struct MenuOverlayView: View {
    @ObservedObject var model: GameModel

    var body: some View {

        ZStack {
            LinearGradient(
                colors: [Color.black.opacity(0.25), Color.black.opacity(0.62)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    Text("🤖🌱")
                        .font(.system(size: 44))
                    Text("SeedWorks")
                        .font(.system(size: 52, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white)
                        .shadow(radius: 6)
                    Text("Explore an endless seeded world.\nCraft, build conveyor factories,\nand grow a village of robots and neighbours.")
                        .font(.system(size: 17, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)

                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            Text("🌱 Seed")
                                .font(.system(size: 16, weight: .bold, design: .monospaced))
                                .foregroundColor(.white)
                            TextField("12345", text: $model.seedText)
                                .keyboardType(.numberPad)
                                .font(.system(size: 18, weight: .bold, design: .monospaced))
                                .multilineTextAlignment(.center)
                                .padding(.vertical, 10)
                                .background(Color.white.opacity(0.92))
                                .frame(width: 150)
                            Button(action: { model.randomSeed() }) {
                                Text("🎲 Random")
                                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 11)
                                    .background(Color.purple.opacity(0.9))
                            }
                        }
                        Text("Same seed = same world. Enemy lairs guard Rich Crystal Rocks far from spawn.")
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundColor(.white.opacity(0.9))
                            .multilineTextAlignment(.center)

                        Button(action: { model.startNewGame() }) {
                            Text("▶️ Start New World")
                                .font(.system(size: 21, weight: .heavy, design: .monospaced))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(Color.green.opacity(0.95))
                                .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
                        }

                        Button(action: { model.showSettings = true }) {
                            Text("⚙️ Settings")
                                .font(.system(size: 17, weight: .heavy, design: .monospaced))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Color.gray.opacity(0.9))
                                .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
                        }

                        if model.hasSave {
                            Button(action: { model.continueGame() }) {
                                Text("💾 Continue Saved World")
                                    .font(.system(size: 18, weight: .heavy, design: .monospaced))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.blue.opacity(0.92))
                                    .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
                            }
                        }
                    }
                    .padding(18)
                    .hudPanel()
                    .frame(maxWidth: 540)

                    VStack(alignment: .leading, spacing: 7) {
                        Text("How to play")
                            .font(.system(size: 17, weight: .heavy, design: .monospaced))
                        Text("🕹️ Left joystick moves — push fully to sprint. Drag the right side to look. 🎥 resets camera.")
                        Text("🔨 Place a Crafting Table from the hotbar. Most crafting happens at the table.")
                        Text("⛏️ Harvest, ⚔️ Attack, ⬆️ Jump. Craft axes, pickaxes, swords and upgrades.")
                        Text("➡️ Conveyor belts carry items to the Core or a Big Chest. Chain them! Extractors must face their resource.")
                        Text("🤖 Helper Robots harvest. 🛡️ Fighter Robots follow and fight.")
                        Text("⚡ Coal is MAIN power (+800/generator). Solar is only +1 — hundreds needed! Batteries power far lamps with no wire.")
                        Text("⭐ Upgrade the Core in the Guide to unlock eras: Survival → Automation → Industry → Village → Expedition.")
                        Text("🏡 Villagers move in as your base grows. Talk to them for quests and give them jobs.")
                        Text("👹 Enemy colonies guard Rich Crystal Rocks in their lairs.")
                    }
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(16)
                    .hudPanel()
                    .frame(maxWidth: 540, alignment: .leading)
                }
                .padding(.vertical, 28)
                .padding(.horizontal, 20)
            }
        }
    }
}

struct PauseOverlayView: View {
    @ObservedObject var model: GameModel

    var body: some View {

        ZStack {
            Color.black.opacity(0.62)
                .ignoresSafeArea()
            VStack(spacing: 16) {
                Text("⏸️ Paused")
                    .font(.system(size: 36, weight: .heavy, design: .monospaced))
                    .foregroundColor(.white)
                Text("Seed \(model.seed) • \(model.buildings.count) machines • \(model.robots.count) robots • \(model.villagers.count) villagers • \(model.clearedLairs.count) lairs cleared")
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.9))
                    .multilineTextAlignment(.center)

                Button(action: { model.resumeGame() }) {
                    Text("▶️ Keep Playing")
                        .font(.system(size: 19, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white)
                        .frame(width: 300)
                        .padding(.vertical, 14)
                        .background(Color.green.opacity(0.95))
                        .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
                }
                Button(action: {
                    model.saveGame()
                    model.showMessage("💾 Saved.")
                    model.resumeGame()
                }) {
                    Text("💾 Save Now")
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                        .frame(width: 300)
                        .padding(.vertical, 13)
                        .background(Color.blue.opacity(0.92))
                        .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
                }
                Button(action: { model.showSettings = true }) {
                    Text("⚙️ Settings")
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                        .frame(width: 300)
                        .padding(.vertical, 13)
                        .background(Color.purple.opacity(0.9))
                        .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
                }
                Button(action: { model.saveAndGoToMenu() }) {
                    Text("🏠 Save & Main Menu")
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                        .frame(width: 300)
                        .padding(.vertical, 13)
                        .background(Color.gray.opacity(0.9))
                        .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
                }
                Text("Your world also saves by itself every 20 seconds.")
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.85))
            }
            .padding(24)
        }
    }
}
