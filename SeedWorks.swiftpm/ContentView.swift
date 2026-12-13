import SwiftUI
import SceneKit
import UIKit
import Combine

// MARK: - SceneKit view

struct GameSceneView: UIViewRepresentable {
    let model: GameModel

    func makeUIView(context: Context) -> SCNView {
        let view: SCNView = SCNView()
        view.scene = model.scene
        view.backgroundColor = .black
        view.antialiasingMode = .multisampling2X
        view.preferredFramesPerSecond = 60
        view.rendersContinuously = true
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        if view.scene !== model.scene {
            view.scene = model.scene
        }
    }
}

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

// MARK: - Main view

struct ContentView: View {
    @StateObject private var model: GameModel = GameModel()
    @State private var lastLookTranslation: CGSize = .zero
    @State private var lastTick: Date?
    @State private var selectedSlot: Int = 0
    @State private var craftCategory: RecipeCategory = .machines

    private let timer = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                GameSceneView(model: model)
                    .ignoresSafeArea()

                if model.phase == .playing {
                    // Camera drag: right side of the screen only.
                    HStack(spacing: 0) {
                        Color.clear
                            .frame(width: geometry.size.width * 0.4)
                            .allowsHitTesting(false)
                        Color.clear
                            .contentShape(Rectangle())
                            .simultaneousGesture(
                                DragGesture(minimumDistance: 2)
                                    .onChanged { value in
                                        let dx: CGFloat = value.translation.width - lastLookTranslation.width
                                        let dy: CGFloat = value.translation.height - lastLookTranslation.height
                                        lastLookTranslation = value.translation
                                        model.look(dx: dx, dy: dy)
                                    }
                                    .onEnded { _ in
                                        lastLookTranslation = .zero
                                    }
                            )
                    }
                    .ignoresSafeArea()
                }

                if model.phase == .playing || model.phase == .paused {
                    hud(size: geometry.size)
                }

                if model.phase == .menu {
                    menuOverlay
                } else if model.phase == .paused {
                    pauseOverlay
                }
            }
        }
        .onReceive(timer) { now in
            let dt: Float
            if let last = lastTick {
                let raw: Double = now.timeIntervalSince(last)
                dt = Float(min(max(raw, 1.0 / 60.0), 1.0 / 15.0))
            } else {
                dt = 1.0 / 30.0
            }
            lastTick = now
            model.update(dt: dt)
        }
        .statusBarHidden(true)
    }

    // MARK: Clean HUD (exact positions, no full-screen layers)

    private func hud(size: CGSize) -> some View {
        let width: CGFloat = size.width
        let height: CGFloat = size.height
        return ZStack {
            // Crosshair
            Text("+")
                .font(.system(size: 26, weight: .light, design: .monospaced))
                .foregroundColor(.white.opacity(0.85))
                .shadow(radius: 2)
                .position(x: width / 2, y: height / 2)
                .allowsHitTesting(false)

            // Objective, top-left only
            Text(model.objectiveText)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
                .lineLimit(2)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(width: min(370, width * 0.44), alignment: .leading)
                .background(Color.black.opacity(0.5))
                .overlay(Rectangle().stroke(Color.white.opacity(0.4), lineWidth: 2))
                .position(x: 14 + min(370, width * 0.44) / 2, y: 36)
                .allowsHitTesting(false)

            // Top-right buttons: Craft, Map, Camera, Pause
            HStack(spacing: 8) {
                squareButton(title: "🔨", label: "Craft") {
                    model.showCrafting.toggle()
                }
                squareButton(title: "🗺️", label: "Map") {
                    model.showMap.toggle()
                }
                squareButton(title: "🎥", label: "Camera") {
                    model.resetCamera()
                }
                squareButton(title: "⏸️", label: "Pause") {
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
                    .background(Color.black.opacity(0.65))
                    .overlay(Rectangle().stroke(Color.white.opacity(0.4), lineWidth: 2))
                    .position(x: width / 2, y: height - 196)
                    .allowsHitTesting(false)
            }

            // Build confirm
            if model.selectedBuilding != nil {
                buildConfirmBar
                    .position(x: width / 2, y: height - 128)
            }

            // Hearts + power/storage above hotbar
            HStack {
                heartsView
                Spacer()
                Text("⚡\(model.powerUsed)/\(model.powerGenerated)  📦\(model.totalStored)/\(model.storageCapacity)")
                    .font(.system(size: 13, weight: .heavy, design: .monospaced))
                    .foregroundColor(.white)
                    .shadow(radius: 2)
            }
            .frame(width: 318)
            .position(x: width / 2, y: height - 84)
            .allowsHitTesting(false)

            // Hotbar: Hand, Table, Axe, Pickaxe, Sword
            hotbar
                .position(x: width / 2, y: height - 42)

            // Action buttons, bottom-right
            VStack(spacing: 10) {
                roundButton(title: "⬆️", size: 56) { model.jump() }
                HStack(spacing: 12) {
                    VStack(spacing: 4) {
                        roundButton(title: "⛏️", size: 72) { model.harvest() }
                        Text("Harvest")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .shadow(radius: 2)
                    }
                    VStack(spacing: 4) {
                        roundButton(title: "⚔️", size: 84) { model.attack() }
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
                        .background(Color.black.opacity(0.6))
                        .overlay(Rectangle().stroke(Color.white.opacity(0.4), lineWidth: 2))
                        .allowsHitTesting(false)
                }
            }
            .position(x: width - 112, y: height - 205)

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

            // Panels
            if model.showCrafting {
                craftingPanel(size: size)
            }
            if model.showMap {
                mapPanel(size: size)
            }
            if let villagerIndex = model.talkingVillager {
                talkPanel(villagerIndex: villagerIndex, size: size)
            }
        }
    }

    private var heartsView: some View {
        HStack(spacing: 1) {
            ForEach(0..<10, id: \.self) { index in
                let threshold: Float = Float(index + 1) * 10
                Text(model.playerHealth >= threshold ? "❤️" : (model.playerHealth >= threshold - 5 ? "💔" : "🖤"))
                    .font(.system(size: 14))
            }
        }
        .shadow(radius: 2)
    }

    private var hotbar: some View {
        HStack(spacing: 0) {
            hotbarSlot(index: 0, icon: "✋", label: "Hand")
            hotbarSlot(index: 1, icon: "🔨", label: "Table")
            hotbarSlot(index: 2, icon: "🪓", label: model.axeLevel > 0 ? "Axe \(model.axeLevel)" : "Axe")
            hotbarSlot(index: 3, icon: "⛏️", label: model.pickLevel > 0 ? "Pick \(model.pickLevel)" : "Pick")
            hotbarSlot(index: 4, icon: "🗡️", label: model.swordLevel > 0 ? "Sword \(model.swordLevel)" : "Sword")
        }
        .padding(4)
        .background(Color.black.opacity(0.55))
        .overlay(Rectangle().stroke(Color.white.opacity(0.65), lineWidth: 3))
    }

    private func hotbarSlot(index: Int, icon: String, label: String) -> some View {
        let selected: Bool = selectedSlot == index
        return Button(action: {
            selectedSlot = index
            if index == 1 {
                model.selectBuilding(.craftingTable)
            } else {
                if model.selectedBuilding != nil {
                    model.cancelBuild()
                }
                if index == 2 && model.axeLevel == 0 {
                    model.showMessage("🪓 Craft an axe at your Crafting Table 🔨")
                } else if index == 3 && model.pickLevel == 0 {
                    model.showMessage("⛏️ Craft a pickaxe at your Crafting Table 🔨")
                } else if index == 4 && model.swordLevel == 0 {
                    model.showMessage("🗡️ Craft a sword at your Crafting Table 🔨")
                }
            }
        }) {
            VStack(spacing: 1) {
                Text(icon)
                    .font(.system(size: 25))
                Text(label)
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .lineLimit(1)
            }
            .foregroundColor(.white)
            .frame(width: 60, height: 58)
            .background(selected ? Color.white.opacity(0.32) : Color.white.opacity(0.08))
            .overlay(
                Rectangle()
                    .stroke(selected ? Color.white : Color.black.opacity(0.65), lineWidth: selected ? 4 : 2)
            )
        }
    }

    private func squareButton(title: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text(title)
                    .font(.system(size: 21))
                Text(label)
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
            }
            .foregroundColor(.white)
            .frame(width: 58, height: 54)
            .background(Color.black.opacity(0.55))
            .overlay(Rectangle().stroke(Color.white.opacity(0.55), lineWidth: 2))
        }
    }

    private func roundButton(title: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: size * 0.42, weight: .heavy))
                .foregroundColor(.white)
                .frame(width: size, height: size)
                .background(Color.black.opacity(0.45))
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 2.5))
        }
    }

    private var buildConfirmBar: some View {
        VStack(spacing: 8) {
            if let kind = model.selectedBuilding {
                Text("\(kind.icon) \(kind.title) — \(model.buildHint)")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.65))
                    .overlay(Rectangle().stroke(Color.white.opacity(0.45), lineWidth: 2))
            }
            HStack(spacing: 10) {
                Button(action: { model.cancelBuild() }) {
                    Text("✕ Cancel")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.red.opacity(0.88))
                        .overlay(Rectangle().stroke(Color.white.opacity(0.6), lineWidth: 2))
                }
                Button(action: { model.rotatePreview() }) {
                    Text("⟳ Rotate")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.gray.opacity(0.88))
                        .overlay(Rectangle().stroke(Color.white.opacity(0.6), lineWidth: 2))
                }
                Button(action: { model.confirmBuild() }) {
                    Text("✅ CONFIRM")
                        .font(.system(size: 17, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(model.buildValid ? Color.green.opacity(0.95) : Color.gray.opacity(0.7))
                        .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 2))
                }
            }
        }
    }

    // MARK: Crafting panel

    private func craftingPanel(size: CGSize) -> some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { model.showCrafting = false }
            VStack(spacing: 10) {
                HStack {
                    Text("🔨 Crafting Table")
                        .font(.system(size: 20, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: { model.showCrafting = false }) {
                        Text("✕")
                            .font(.system(size: 19, weight: .heavy))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.red.opacity(0.85))
                            .overlay(Rectangle().stroke(Color.white.opacity(0.6), lineWidth: 2))
                    }
                }
                // Resource counts live here now, not on the main screen.
                HStack(spacing: 5) {
                    ForEach(ResourceKind.allCases, id: \.self) { kind in
                        VStack(spacing: 0) {
                            Text(kind.icon)
                                .font(.system(size: 16))
                            Text("\(model.amount(kind))")
                                .font(.system(size: 12, weight: .heavy, design: .monospaced))
                        }
                        .foregroundColor(.white)
                        .frame(width: 52, height: 46)
                        .background(Color.white.opacity(0.1))
                        .overlay(Rectangle().stroke(Color.white.opacity(0.4), lineWidth: 2))
                    }
                }
                if !model.hasCraftingTable {
                    Text("Place a Crafting Table first: hotbar 🔨 Table (costs 8 🪵), then stand near it.")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundColor(.yellow)
                        .multilineTextAlignment(.center)
                } else if !model.nearCraftingTable {
                    Text("Walk to your Crafting Table to craft. 🔨")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundColor(.yellow)
                        .multilineTextAlignment(.center)
                }
                HStack(spacing: 8) {
                    ForEach(RecipeCategory.allCases, id: \.self) { category in
                        Button(action: { craftCategory = category }) {
                            Text(category.rawValue)
                                .font(.system(size: 15, weight: .heavy, design: .monospaced))
                                .foregroundColor(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 10)
                                .background(craftCategory == category ? Color.green.opacity(0.9) : Color.white.opacity(0.14))
                                .overlay(Rectangle().stroke(Color.white.opacity(0.5), lineWidth: 2))
                        }
                    }
                }
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(model.recipes(in: craftCategory), id: \.id) { recipe in
                            recipeCard(recipe: recipe)
                        }
                    }
                    .padding(.horizontal, 2)
                }
                HStack(spacing: 8) {
                    Button(action: {
                        model.helperGuardMode.toggle()
                        model.showMessage(model.helperGuardMode ? "🤖 Helpers: harvest near base only." : "🤖 Helpers: harvest anywhere.")
                        model.saveGame()
                    }) {
                        Text(model.helperGuardMode ? "🤖 Helpers: Base" : "🤖 Helpers: Roam")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.blue.opacity(0.85))
                            .overlay(Rectangle().stroke(Color.white.opacity(0.5), lineWidth: 2))
                    }
                    Button(action: {
                        model.fighterGuardMode.toggle()
                        model.showMessage(model.fighterGuardMode ? "🛡️ Fighters: guard the base." : "🛡️ Fighters: follow you.")
                        model.saveGame()
                    }) {
                        Text(model.fighterGuardMode ? "🛡️ Fighters: Base" : "🛡️ Fighters: Follow")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.red.opacity(0.8))
                            .overlay(Rectangle().stroke(Color.white.opacity(0.5), lineWidth: 2))
                    }
                    Button(action: {
                        model.showCrafting = false
                        model.demolishNearest()
                    }) {
                        Text("🧱 Demolish nearest")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.gray.opacity(0.9))
                            .overlay(Rectangle().stroke(Color.white.opacity(0.5), lineWidth: 2))
                    }
                }
            }
            .padding(18)
            .frame(width: min(size.width - 60, 720), height: min(size.height - 70, 640))
            .background(Color(red: 0.16, green: 0.16, blue: 0.16).opacity(0.97))
            .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
        }
    }

    private func recipeCard(recipe: Recipe) -> some View {
        let owned: Bool = model.recipeOwned(recipe)
        let locked: String? = model.recipeLockedReason(recipe)
        let affordable: Bool = model.canAffordRecipe(recipe)
        let usable: Bool = model.nearCraftingTable && !owned && locked == nil
        return Button(action: { model.craft(recipe) }) {
            VStack(spacing: 4) {
                Text(recipe.icon)
                    .font(.system(size: 32))
                Text(recipe.title)
                    .font(.system(size: 14, weight: .heavy, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(height: 36)
                Text(owned ? "✅ Owned" : recipe.costText)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                Text(locked ?? recipe.detail)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(height: 28)
                    .opacity(0.9)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .padding(.horizontal, 8)
            .background(owned ? Color.green.opacity(0.55) : Color.white.opacity(affordable && usable ? 0.16 : 0.07))
            .overlay(Rectangle().stroke(Color.white.opacity(0.4), lineWidth: 2))
            .opacity(usable || owned ? 1.0 : 0.62)
        }
    }

    // MARK: Map panel

    private func mapPanel(size: CGSize) -> some View {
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

    // MARK: Villager talk panel

    private func talkPanel(villagerIndex: Int, size: CGSize) -> some View {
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
                    Button(action: { model.talkingVillager = nil }) {
                        Text("👋 Bye")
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
                .overlay(Rectangle().stroke(Color.white.opacity(0.7), lineWidth: 3))
            }
        }
    }

    // MARK: Menu and pause

    private var menuOverlay: some View {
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
                    .background(Color.black.opacity(0.5))
                    .overlay(Rectangle().stroke(Color.white.opacity(0.5), lineWidth: 3))
                    .frame(maxWidth: 540)

                    VStack(alignment: .leading, spacing: 7) {
                        Text("How to play")
                            .font(.system(size: 17, weight: .heavy, design: .monospaced))
                        Text("🕹️ Left joystick moves — push fully to sprint. Drag the right side to look. 🎥 resets camera.")
                        Text("🔨 Place a Crafting Table from the hotbar. Most crafting happens at the table.")
                        Text("⛏️ Harvest, ⚔️ Attack, ⬆️ Jump. Craft axes, pickaxes, swords and upgrades.")
                        Text("➡️ Conveyor belts carry output to the Core or a Silo. Chain them!")
                        Text("🤖 Helper Robots harvest. 🛡️ Fighter Robots follow and fight.")
                        Text("🏡 Villagers move in as your base grows. Talk to them for daily quests.")
                        Text("👹 Enemy colonies guard Rich Crystal Rocks in their lairs.")
                    }
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(16)
                    .background(Color.black.opacity(0.45))
                    .overlay(Rectangle().stroke(Color.white.opacity(0.45), lineWidth: 3))
                    .frame(maxWidth: 540, alignment: .leading)
                }
                .padding(.vertical, 28)
                .padding(.horizontal, 20)
            }
        }
    }

    private var pauseOverlay: some View {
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
