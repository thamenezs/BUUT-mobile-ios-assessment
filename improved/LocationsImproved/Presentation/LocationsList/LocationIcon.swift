import SwiftUI

/// Rounded square with a pin, or a location arrow for the nearest place. Decorative for VoiceOver.
struct LocationIcon: View {
	let color: BrandIconColor
	let isNearby: Bool

	var body: some View {
		Image(systemName: isNearby ? "location.fill" : "mappin.and.ellipse")
			.font(.title3.bold())
			.foregroundStyle(color.usesDarkGlyph ? Color(white: 0.12) : .white)
			.frame(width: 44, height: 44)
			.background(Color(color.rawValue), in: .rect(cornerRadius: 10))
			.accessibilityHidden(true)
	}
}
