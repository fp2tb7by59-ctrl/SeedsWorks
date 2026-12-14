import SwiftUI

// Context action chips (split from ContentView for build speed).

struct ContextButtonsView: View {
    @ObservedObject var model: GameModel

    var body: some View {
    VStack(spacing: 8) {
                if model.nearestBuilding(maxDistance: 7) != nil {
                    contextButton("Erase · half back") { model.demolishNearest() }
                }
                if let near = model.nearestBuilding(maxDistance: 6), near.kind == .storage {
                    contextButton("Chest filter: \(near.filterKind?.title ?? "All")") { model.cycleChestFilter() }
                }
                if let near = model.nearestBuilding(maxDistance: 6), near.kind.isExtractor {
                    contextButton("Upgrade \(near.kind.title) Lv\(near.level)") { model.upgradeNearestExtractor() }
                }
                if let near = model.nearestBuilding(maxDistance: 6), near.kind == .cavePortal {
                    contextButton(model.inCave ? "Exit cave" : "Enter cave") { model.enterCave() }
                }
                if model.nearestSheep(maxDistance: 4.5) != nil {
                    contextButton("Shear sheep for wool") { model.shearSheep() }
                }
                if model.nearPond() {
                    contextButton("Fish at pond") { model.goFishing() }
                }
                if let near = model.nearestBuilding(maxDistance: 6), near.kind == .beehive {
                    contextButton("Collect honey (\(near.buffer))") { model.harvestHoney() }
                }
                if let near = model.nearestBuilding(maxDistance: 5), near.kind == .bed {
                    contextButton("Sleep until morning") { model.sleepInBed() }
                }
                if let near = model.nearestBuilding(maxDistance: 6), near.kind == .campfire || near.kind == .stove {
                    contextButton("Cook meal · 2 apples") { model.cookMeal() }
                }
                if model.amount(.meal) > 0 || model.amount(.apple) > 0 {
                    contextButton("Eat · meals \(model.amount(.meal)) · apples \(model.amount(.apple))") { model.eatFood() }
                }
                if let robot = model.nearestRobot(maxDistance: 6) {
                    contextButton("Robot settings · battery \(Int(robot.battery))%") { model.toggleNearestRobotMode() }
                }
    }

    }

    private func contextButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color.black.opacity(0.62)))
                .overlay(Capsule().stroke(Color.white.opacity(0.3), lineWidth: 1.5))
        }
    }
}
