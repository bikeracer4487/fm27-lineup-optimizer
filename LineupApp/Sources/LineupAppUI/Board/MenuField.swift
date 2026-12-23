import SwiftUI

/// A field that opens a list when clicked, drawn as a pop-up button is.
struct MenuField: View {
    let text: String
    let width: CGFloat

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.s) {
            Text(text)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.up.chevron.down")
                .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
                .accessibilityHidden(true)
        }
        .font(Theme.Typeface.text())
        .foregroundStyle(Theme.Colour.ink)
        .padding(.horizontal, Theme.Field.horizontalPadding)
        .frame(width: width, height: Theme.Field.height, alignment: .leading)
        .background(Theme.Colour.field, in: RoundedRectangle(cornerRadius: Theme.Field.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Field.cornerRadius)
                .strokeBorder(Theme.Colour.ink, lineWidth: Theme.Field.lineWidth)
        }
        .contentShape(RoundedRectangle(cornerRadius: Theme.Field.cornerRadius))
    }
}
