import SwiftUI

struct NearYouBadge: View {
	let color: BrandIconColor

	var body: some View {
		Text("Near you")
			.font(.caption.bold())
			.foregroundStyle(color.usesDarkGlyph ? Color(white: 0.12) : .white)
			.padding(.horizontal, 8)
			.padding(.vertical, 4)
			.background(Color(color.rawValue), in: .capsule)
	}
}
