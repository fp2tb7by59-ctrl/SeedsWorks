import SwiftUI

// Guide tab: eras, contracts, blueprints, tech, achievements.

struct GuideView: View {
    @ObservedObject var model: GameModel
    let size: CGSize

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                GuideCoreSection(model: model)
                GuideContractsSection(model: model)
                GuideBlueprintsSection(model: model)
                GuideProgressSection(model: model)
                GuideTechSection(model: model)
            }
        }
        .frame(maxHeight: size.height * 0.52)
    }
}
