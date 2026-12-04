/// Icon fills from the brand palette (asset catalog names).
enum BrandIconColor: String, CaseIterable, Sendable {
	case purple = "BrandPurple"
	case pink = "BrandPink"
	case cyan = "BrandCyan"
	case yellow = "BrandYellow"

	/// Light fills need dark glyphs for contrast; darker fills keep white.
	var usesDarkGlyph: Bool {
		switch self {
		case .yellow, .cyan: true
		case .purple, .pink: false
		}
	}

	/// Stable per place: derived from the coordinate, so a place keeps its color across launches.
	static func forCoordinate(latitude: Double, longitude: Double) -> BrandIconColor {
		let hash = latitude.bitPattern &+ longitude.bitPattern
		let index = Int(hash % UInt64(allCases.count))
		return allCases[index]
	}
}
