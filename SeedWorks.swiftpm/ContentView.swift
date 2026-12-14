import SwiftUI
import SceneKit
import UIKit
import Combine

// MARK: - SceneKit view

struct GameSceneView: UIViewRepresentable {
    let model: GameModel
    // Changing this value forces SwiftUI to call updateUIView after a
    // world rebuild. Without it, the representable's inputs look
    // unchanged (same model object) and the update can be skipped.
    let sceneVersion: Int

    func makeUIView(context: Context) -> SCNView {
        let view: SCNView = SCNView()
        view.scene = model.scene
        view.pointOfView = model.cameraNode
        view.backgroundColor = .black
        view.antialiasingMode = model.qualityHigh ? .multisampling2X : .none
        view.preferredFramesPerSecond = model.qualityHigh ? 60 : 30
        view.rendersContinuously = true
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        if view.scene !== model.scene {
            view.scene = model.scene
        }
        // The camera node is rebuilt with each world; without this the
        // view keeps looking through the old, removed camera and the
        // picture does not follow the player.
        if view.pointOfView !== model.cameraNode {
            view.pointOfView = model.cameraNode
        }
        let wantedAntialiasing: SCNAntialiasingMode = model.qualityHigh ? .multisampling2X : .none
        if view.antialiasingMode != wantedAntialiasing {
            view.antialiasingMode = wantedAntialiasing
        }
        let wantedFPS: Int = model.qualityHigh ? 60 : 30
        if view.preferredFramesPerSecond != wantedFPS {
            view.preferredFramesPerSecond = wantedFPS
        }
    }
}

// MARK: - Main view

struct ContentView: View {
    @StateObject private var model: GameModel = GameModel()
    @State private var lastLookTranslation: CGSize = .zero
    @State private var lastTick: Date?
    @State private var selectedSlot: Int = 0

    private let timer = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                GameSceneView(model: model, sceneVersion: model.sceneVersion)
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
                    MenuOverlayView(model: model)
                } else if model.phase == .paused {
                    PauseOverlayView(model: model)
                }

                if model.showSettings {
                    SettingsView(model: model)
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
                .background(Color.black.opacity(0.5))
                .overlay(Rectangle().stroke(Color.white.opacity(0.4), lineWidth: 2))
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
                Text("\(model.clockText) · ☀️ Solar \(Int(model.daylightFactor * 100))%")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.9))
                Text("🍗 Hunger \(Int(model.hunger))/100 · 🏆 \(model.unlockedAchievements.count)/\(model.allAchievements.count) achievements")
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
                squareButton(title: "📦", label: "Inventory") {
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

            // Hearts + power/storage above hotbar (hidden while building:
            // the hotbar was a mess during machine placement)
            if model.selectedBuilding == nil {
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

            hotbar
                .position(x: width / 2, y: height - 42)
            }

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

            // Context buttons for what you are pointing at / standing near
            if model.selectedBuilding == nil {
                VStack(spacing: 8) {
                    if model.nearestBuilding(maxDistance: 7) != nil {
                        contextButton("🧹 Erase (half back)") { model.demolishNearest() }
                    }
                    if let near = model.nearestBuilding(maxDistance: 6), near.kind == .storage {
                        contextButton("📦 Chest filter: \(near.filterKind?.title ?? "All")") { model.cycleChestFilter() }
                    }
                    if let near = model.nearestBuilding(maxDistance: 6), near.kind.isExtractor {
                        contextButton("⬆️ Upgrade \(near.kind.title) Lv\(near.level)") { model.upgradeNearestExtractor() }
                    }
                    if let near = model.nearestBuilding(maxDistance: 5), near.kind == .bed {
                        contextButton("🛏️ Sleep until morning") { model.sleepInBed() }
                    }
                    if let near = model.nearestBuilding(maxDistance: 6), near.kind == .campfire || near.kind == .stove {
                        contextButton("🍲 Cook meal (2🍎)") { model.cookMeal() }
                    }
                    if model.amount(.meal) > 0 || model.amount(.apple) > 0 {
                        contextButton("🍗 Eat (🍲\(model.amount(.meal)) 🍎\(model.amount(.apple)))") { model.eatFood() }
                    }
                    if let robot = model.nearestRobot(maxDistance: 6) {
                        contextButton("🤖 Robot settings · 🔋\(Int(robot.battery))%") { model.toggleNearestRobotMode() }
                    }
                }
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

            // Panels
            if model.showCrafting {
                CraftingPanelView(model: model, size: size)
            }
            if model.showMap {
                MapPanelView(model: model, size: size)
            }
            if let villagerIndex = model.talkingVillager {
                TalkPanelView(model: model, villagerIndex: villagerIndex, size: size)
            }
        }
    }

    private func contextButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.black.opacity(0.72))
                .overlay(Rectangle().stroke(Color.white.opacity(0.6), lineWidth: 2))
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
            hotbarSlot(index: 0, icon: "✋", label: "Hand", toolLevel: -1)
            hotbarSlot(index: 1, icon: "🪓", label: "Axe", toolLevel: model.axeLevel)
            hotbarSlot(index: 2, icon: "⛏️", label: "Pick", toolLevel: model.pickLevel)
            hotbarSlot(index: 3, icon: "🗡️", label: "Sword", toolLevel: model.swordLevel)
        }
        .padding(4)
        .background(Color.black.opacity(0.55))
        .overlay(Rectangle().stroke(Color.white.opacity(0.65), lineWidth: 3))
    }

    // Tools are not in the hotbar until crafted, like Minecraft:
    // empty dark slot first, then a framed tool slot with tier stars.
    private func hotbarSlot(index: Int, icon: String, label: String, toolLevel: Int) -> some View {
        let selected: Bool = selectedSlot == index
        return Button(action: {
            selectedSlot = index
            if model.selectedBuilding != nil {
                model.cancelBuild()
            }
            if index == 1 && model.axeLevel == 0 {
                model.showMessage("🪓 Craft an axe at your Crafting Table (📦 Inventory near it)")
            } else if index == 2 && model.pickLevel == 0 {
                model.showMessage("⛏️ Craft a pickaxe at your Crafting Table (📦 Inventory near it)")
            } else if index == 3 && model.swordLevel == 0 {
                model.showMessage("🗡️ Craft a sword at your Crafting Table (📦 Inventory near it)")
            }
        }) {
            VStack(spacing: 1) {
                if toolLevel == 0 {
                    Text("·")
                        .font(.system(size: 25, weight: .heavy))
                        .foregroundColor(.white.opacity(0.25))
                    Text("Empty")
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white.opacity(0.35))
                } else {
                    Text(icon)
                        .font(.system(size: 25))
                    Text(toolLevel > 0 ? label + " " + String(repeating: "★", count: toolLevel) : label)
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundColor(toolLevel >= 3 ? .yellow : .white)
                        .lineLimit(1)
                }
            }
            .foregroundColor(.white)
            .frame(width: 60, height: 58)
            .background(toolLevel == 0 ? Color.black.opacity(0.55) : (selected ? Color.white.opacity(0.32) : Color(red: 0.35, green: 0.24, blue: 0.14).opacity(0.85)))
            .overlay(
                Rectangle()
                    .stroke(selected ? Color.white : (toolLevel >= 3 ? Color.yellow : (toolLevel > 0 ? Color(red: 0.75, green: 0.55, blue: 0.3) : Color.black.opacity(0.65))), lineWidth: selected ? 4 : 2)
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

    private func nudgeButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .heavy, design: .monospaced))
                .foregroundColor(.white)
                .frame(width: 44, height: 36)
                .background(Color.black.opacity(0.65))
                .overlay(Rectangle().stroke(Color.white.opacity(0.55), lineWidth: 2))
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
            HStack(spacing: 6) {
                Text("Micro-adjust")
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .foregroundColor(.white.opacity(0.8))
                nudgeButton("◀") { model.nudgePreview(dx: -0.5, dz: 0) }
                nudgeButton("▶") { model.nudgePreview(dx: 0.5, dz: 0) }
                nudgeButton("▲") { model.nudgePreview(dx: 0, dz: -0.5) }
                nudgeButton("▼") { model.nudgePreview(dx: 0, dz: 0.5) }
                nudgeButton("⟲") { model.resetNudge() }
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
}
