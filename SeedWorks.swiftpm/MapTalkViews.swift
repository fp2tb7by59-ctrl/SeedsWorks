import SwiftUI
import SceneKit

// Map and villager talk panels, split out of ContentView.swift so each
// file builds within Swift Playground's 30-second thunk limit.

struct MapPanelView: View {
    @ObservedObject var model: GameModel
    let size: CGSize

    var body: some View {

        let panelSize: CGFloat = min(size.width - 80, size.height - 110, 560)
        let scale: CGFloat = panelSize / 240
        return ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { model.showMap = false }
            VStack(spacing: 10) {
                HStack {
                    Text("🗺️ Map — seed \(model.seed)")
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: { model.showMap = false }) {
                        Text("✕")
                            .font(.system(size: 19, weight: .heavy))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.red.opacity(0.85))
                            .overlay(Rectangle().stroke(Color.white.opacity(0.6), lineWidth: 2))
                    }
                }
                ZStack {
                    Rectangle()
                        .fill(Color(red: 0.2, green: 0.38, blue: 0.22))
                    // Lairs
                    ForEach(Array(model.lairs.values), id: \.id) { lair in
                        Text(lair.cleared ? "🏳️" : "👹")
                            .font(.system(size: 17))
                            .position(mapPoint(world: lair.position, panel: panelSize, scale: scale))
                    }
                    // Machines
                    ForEach(model.buildings, id: \.id) { building in
                        Rectangle()
                            .fill(Color.cyan)
                            .frame(width: 7, height: 7)
                            .position(mapPoint(world: building.position, panel: panelSize, scale: scale))
                    }
                    // Villagers
                    ForEach(model.villagers, id: \.index) { villager in
                        Circle()
                            .fill(Color.green)
                            .frame(width: 9, height: 9)
                            .position(mapPoint(world: villager.position, panel: panelSize, scale: scale))
                    }
                    // Core
                    Text("⭐")
                        .font(.system(size: 19))
                        .position(mapPoint(world: model.corePosition, panel: panelSize, scale: scale))
                    // Player (centre)
                    Text("🧑")
                        .font(.system(size: 21))
                        .position(x: panelSize / 2, y: panelSize / 2)
                    Text("N")
                        .font(.system(size: 15, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white)
                        .position(x: panelSize / 2, y: 16)
                }
                .frame(width: panelSize, height: panelSize)
                .clipped()
                .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
                Text("🧑 you   ⭐ Core   🟦 machines   🟢 villagers   👹 lair   🏳️ cleared lair")
                Text(model.landmarkHintText)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(.yellow)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
            }
            .padding(18)
            .background(Color(red: 0.16, green: 0.16, blue: 0.16).opacity(0.97))
            .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
        }
    }

    private func mapPoint(world: SCNVector3, panel: CGFloat, scale: CGFloat) -> CGPoint {

        let dx: CGFloat = CGFloat(world.x - model.playerPosition.x) * scale
        let dz: CGFloat = CGFloat(world.z - model.playerPosition.z) * scale
        return CGPoint(x: panel / 2 + dx, y: panel / 2 + dz)
    }
}

struct TalkPanelView: View {
    @ObservedObject var model: GameModel
    let villagerIndex: Int
    let size: CGSize

    var body: some View {

        var villager: Villager?
        for candidate in model.villagers {
            if candidate.index == villagerIndex {
                villager = candidate
            }
        }
        return ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture { model.talkingVillager = nil }
            if let villager = villager {
                VStack(spacing: 14) {
                    Text("🏡 \(villager.name)")
                        .font(.system(size: 26, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white)
                    Text("\"\(model.questText(for: villager))\"")
                        .font(.system(size: 17, weight: .medium, design: .monospaced))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                    if let quest = villager.quest, !quest.claimed {
                        Text("Progress: \(model.questProgress(quest))/\(quest.target)   Reward: +\(quest.rewardAmount) \(quest.rewardResource.icon) +10 🪵")
                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                            .foregroundColor(.yellow)
                            .multilineTextAlignment(.center)
                        Button(action: {
                            model.claimQuest(for: villager)
                            model.talkingVillager = nil
                        }) {
                            Text(model.questComplete(quest) ? "🎁 Claim Reward" : "Not finished yet")
                                .font(.system(size: 18, weight: .heavy, design: .monospaced))
                                .foregroundColor(.white)
                                .frame(width: 300)
                                .padding(.vertical, 14)
                                .background(model.questComplete(quest) ? Color.green.opacity(0.95) : Color.gray.opacity(0.8))
                                .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
                        }
                    }
                    Text("Job: \(model.job(for: villager).title) — \(model.job(for: villager).detail)")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundColor(.yellow)
                        .multilineTextAlignment(.center)
                    HStack(spacing: 6) {
                        marketButton("Farmer") { model.setJob(.farmer, for: villager) }
                        marketButton("Cook") { model.setJob(.cook, for: villager) }
                        marketButton("Miner") { model.setJob(.miner, for: villager) }
                        marketButton("Trader") { model.setJob(.trader, for: villager) }
                        marketButton("None") { model.setJob(.none, for: villager) }
                    }
                    Text("Market today · your coins: \(model.coins)")
                        .font(.system(size: 15, weight: .heavy, design: .monospaced))
                        .foregroundColor(.yellow)
                    HStack(spacing: 6) {
                        marketButton("Sell wood \(model.marketPrice(.wood))c") { model.sellToMarket(.wood) }
                        marketButton("Sell fish \(model.marketPrice(.fish))c") { model.sellToMarket(.fish) }
                        marketButton("Sell honey \(model.marketPrice(.honey))c") { model.sellToMarket(.honey) }
                    }
                    HStack(spacing: 6) {
                        marketButton("Sell meals \(model.marketPrice(.meal))c") { model.sellToMarket(.meal) }
                        marketButton("Buy seeds \(model.marketPrice(.treeSeed) * 2)c") { model.buyFromMarket(.treeSeed) }
                        marketButton("Buy plate \(model.marketPrice(.ironPlate) * 2)c") { model.buyFromMarket(.ironPlate) }
                        marketButton("Buy coal \(model.marketPrice(.coal) * 2)c") { model.buyFromMarket(.coal) }
                        marketButton("Buy wool \(model.marketPrice(.wool) * 2)c") { model.buyFromMarket(.wool) }
                        marketButton("Buy gear \(model.marketPrice(.gear) * 2)c") { model.buyFromMarket(.gear) }
                    }
                    Button(action: { model.talkingVillager = nil }) {
                        Text("Bye")
                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .frame(width: 300)
                            .padding(.vertical, 12)
                            .background(Color.blue.opacity(0.9))
                            .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
                    }
                    Text("Bigger base = more villagers move in. New quest every day.")
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.85))
                }
                .padding(22)
                .frame(width: min(size.width - 70, 540))
                .background(Color(red: 0.2, green: 0.16, blue: 0.12).opacity(0.97))
                .hudPanel(strong: true)
            }
        }
    }

    private func marketButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .heavy, design: .monospaced))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(Capsule().fill(HudStyle.accent.opacity(0.35)))
                .overlay(Capsule().stroke(HudStyle.accent.opacity(0.7), lineWidth: 1))
        }
    }
}
