import SwiftUI

// Guide tab: eras, contracts, blueprints, tech, achievements.
// Split from CraftingPanelView so each expression type-checks fast.

struct GuideView: View {
    @ObservedObject var model: GameModel
    let size: CGSize

    var body: some View {
    // Description menu: basic blueprint for every machine.
    ScrollView {
        VStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 8) {
                Text("⭐ CORE + ERAS")
                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                    .foregroundColor(.yellow)
                Text(model.coreUpgradeText)
                Text("Eras: 1 Survival · 2 Automation · 3 Industry · 4 Village · 5 Expedition. Locked recipes show the era needed.")
                if model.coreLevel < 5 {
                    Button(action: { model.upgradeCore() }) {
                        Text("Upgrade Core to Lv \(model.coreLevel + 1)")
                            .font(.system(size: 14, weight: .heavy, design: .monospaced))
                            .foregroundColor(.white).padding(10)
                            .background(Capsule().fill(HudStyle.accent.opacity(0.55)))
                    }
                }
                Text("⚡ POWER: Coal Generator +800 is your MAIN power. Solar Panel is only +1 at noon — hundreds needed for a normal base. Battery stores charge and powers lamps/machines within 12m with no wires.")
                    .foregroundColor(.yellow)
                Text(model.landmarkHintText)
                    .foregroundColor(.yellow)
            }
            .font(.system(size: 13, weight: .bold, design: .monospaced))
            .foregroundColor(.white)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.28))
            .overlay(Rectangle().stroke(Color.yellow.opacity(0.7), lineWidth: 2))
            VStack(alignment: .leading, spacing: 8) {
                Text("📜 CONTRACTS (done: \(model.contractsCompleted)) · coins \(model.coins)")
                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                    .foregroundColor(.yellow)
                ForEach(Array(model.contracts.enumerated()), id: \.offset) { pair in
                    HStack(spacing: 8) {
                        Text(model.contractText(pair.element))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                        Spacer()
                        Button(action: { model.deliverContract(index: pair.offset) }) {
                            Text("Deliver")
                                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                                .foregroundColor(.white).padding(.horizontal, 12).padding(.vertical, 8)
                                .background(Capsule().fill(HudStyle.accent.opacity(0.55)))
                        }
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.teal.opacity(0.28))
            .overlay(Rectangle().stroke(Color.yellow.opacity(0.7), lineWidth: 2))
            // Blueprint layout drawings: how to connect.
            VStack(alignment: .leading, spacing: 8) {
                Text("📐 BLUEPRINT LAYOUTS")
                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                    .foregroundColor(.yellow)
                Text("1) BASIC HARVEST LINE\n🌳 Tree\n   ▲ extractor faces tree\n🪚 Extractor\n   │ orange OUTPUT (back)\n➡️➡️ Belt ➡️ (arrow = direction)\n   ▼\n📦 Big Chest / Core")
                Text("2) REFINERY LINE\n⛏️ Drill ─➡️➡️─ 🟢 INPUT 🏭 Refinery 🟠 OUTPUT ─➡️➡️─ 📦 Chest\n⬛ Coal ──➡️➡️─ 🟢 INPUT (refinery needs coal!)\n2 Iron Ore + 1 Coal → 1 Iron Plate\n1 Copper Ore + 1 Coal → 2 Copper Wire")
                Text("3) POWER LINE — COAL IS KING\n⬛ Coal ─➡️➡️─ 🟢 INPUT ⚡ Generator +800 ┈wire┈ machines (14m)\n☀️ Solar +1 only (hundreds needed!) · 📡 Repeater +14m\n🔋 Battery: charge by wire, then powers lamps/machines 12m with NO wire\nNo wire / no coal / empty battery = machine stops. Watch the ⚡ bar!")
                Text("4) ROBOTS\n🔋 Charging Station FIRST, then 🤖 Robot (expensive!)\nBattery drains → robot drives home to charge.")
                Text("5) VILLAGER HOUSE\n🧱🧱🧱\n🧱🛏️🚪  bed + 4 walls = a room\n🧱🧱🧱  + each villager's wish below")
                Text("Villager wishes: Mia: \(model.villagerRequirementText(index: 0)) · Leo: \(model.villagerRequirementText(index: 1)) · Sofia: \(model.villagerRequirementText(index: 2)) · Ben: \(model.villagerRequirementText(index: 3)) · Lena: \(model.villagerRequirementText(index: 4)) · Finn: \(model.villagerRequirementText(index: 5))")
                    .foregroundColor(.yellow)
            }
            .font(.system(size: 13, weight: .bold, design: .monospaced))
            .foregroundColor(.white)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.blue.opacity(0.25))
            .overlay(Rectangle().stroke(Color.yellow.opacity(0.7), lineWidth: 2))

            VStack(alignment: .leading, spacing: 6) {
                Text("🏆 ACHIEVEMENTS \(model.unlockedAchievements.count)/\(model.allAchievements.count)")
                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                    .foregroundColor(.yellow)
                ForEach(model.allAchievements, id: \.id) { achievement in
                    Text("\(model.unlockedAchievements.contains(achievement.id) ? "✅" : "⬜") \(achievement.icon) \(achievement.title) - \(achievement.detail)")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundColor(model.unlockedAchievements.contains(achievement.id) ? .white : .white.opacity(0.55))
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.purple.opacity(0.3))
            .overlay(Rectangle().stroke(Color.yellow.opacity(0.7), lineWidth: 2))
            VStack(alignment: .leading, spacing: 8) {
                Text("Tech tree (stand near a Research Table)")
                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                    .foregroundColor(.yellow)
                ForEach(model.allTech, id: \.id) { tech in
                    Button(action: { model.research(tech) }) {
                        Text("\(model.techLockedReason(tech) ?? "Research") · \(tech.title) - \(tech.detail) · \(formatCostText(for: tech.cost))")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(model.unlockedTech.contains(tech.id) ? .green : (model.techLockedReason(tech) == nil ? .white : .gray))
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Capsule().fill(Color.white.opacity(0.1)))
                    }
                }
                HStack(spacing: 8) {
                    Button(action: { model.copyBlueprint() }) {
                        Text("Copy blueprint (nearby setup)")
                            .font(.system(size: 13, weight: .heavy, design: .monospaced))
                            .foregroundColor(.white).padding(10)
                            .background(Capsule().fill(HudStyle.accent.opacity(0.4)))
                    }
                    Button(action: { model.pasteBlueprint() }) {
                        Text("Paste blueprint (\(model.copiedLayout.count) pieces)")
                            .font(.system(size: 13, weight: .heavy, design: .monospaced))
                            .foregroundColor(.white).padding(10)
                            .background(Capsule().fill(HudStyle.accent.opacity(0.4)))
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .hudPanel(strong: true)
            ForEach(BuildingKind.allCases, id: \.self) { kind in
                HStack(alignment: .top, spacing: 10) {
                    Text(kind.icon)
                        .font(.system(size: 30))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(kind.title)  ·  \(kind.costText)  ·  \(model.eraName(kind.era)) era")
                            .font(.system(size: 15, weight: .heavy, design: .monospaced))
                            .foregroundColor(.white)
                        Text(kind.blueprint)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                }
                .padding(10)
                .background(Color.white.opacity(0.08))
                .overlay(Rectangle().stroke(Color.white.opacity(0.35), lineWidth: 2))
            }
            Text("🌱 Tree farm: punch trees for seeds, plant from Inventory. Seeds snap to a 3m grid, so plant in straight rows. Trees grow in about 3 minutes.")
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(.yellow)
                .padding(10)
        }
    }
    .frame(maxHeight: size.height * 0.52)
    }
}
