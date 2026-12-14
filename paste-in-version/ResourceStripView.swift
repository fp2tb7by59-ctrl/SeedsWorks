import SwiftUI

// Inventory resource counts: custom symbol icons, no emoji,
// two rows of nine so everything fits inside the panel.

struct ResourceStripView: View {
    @ObservedObject var model: GameModel

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 9),
                  spacing: 5) {
            ForEach(ResourceKind.allCases, id: \.self) { kind in
                ResourceCellView(model: model, kind: kind)
            }
        }
    }
}

struct ResourceCellView: View {
    @ObservedObject var model: GameModel
    let kind: ResourceKind

    var body: some View {
        VStack(spacing: 1) {
            Image(systemName: kind.symbolName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(Color(kind.symbolColor))
            Text("\(model.amount(kind))")
                .font(.system(size: 12, weight: .heavy, design: .monospaced))
                .foregroundColor(.white)
            Text(kind.title)
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundColor(.white.opacity(0.6))
                .lineLimit(1)
        }
        .frame(height: 52)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 10)
            .stroke(Color.white.opacity(0.25), lineWidth: 1))
    }
}
