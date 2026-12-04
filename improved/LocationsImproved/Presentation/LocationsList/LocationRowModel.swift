import Foundation

/// What one row shows. Built from a domain `Location`; holds no logic beyond the mapping.
struct LocationRowModel: Identifiable, Equatable, Sendable {
	static let unnamedTitle = "Unnamed location"

	let id: String
	let title: String
	let subtitle: String
	let iconColor: BrandIconColor
	let isNearby: Bool

	init(location: Location, isNearby: Bool) {
		id = location.id
		title = location.name ?? Self.unnamedTitle
		subtitle = "\(Self.format(location.latitude)), \(Self.format(location.longitude))"
		iconColor = .forCoordinate(latitude: location.latitude, longitude: location.longitude)
		self.isNearby = isNearby
	}

	/// Coordinates use a fixed format so a comma-decimal locale does not produce "52,35, 4,83".
	private static func format(_ value: Double) -> String {
		value.formatted(.number.precision(.fractionLength(2)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))
	}
}
