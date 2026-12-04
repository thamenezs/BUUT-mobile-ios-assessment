import Foundation

/// Business rule: the place closest to the user goes first. The rest keep their original order.
enum NearestLocationSorter {
	private static let earthRadiusInKilometers = 6_371.0

	/// Returns the nearest place and the list with that place moved to the front, or `nil` for an empty list.
	static func prioritizingNearest(
		in locations: [Location],
		to coordinate: Coordinate
	) -> (nearest: Location, locations: [Location])? {
		let distances = locations.map { distanceInKilometers(from: coordinate, to: $0.coordinate) }
		guard let nearestIndex = distances.indices.min(by: { distances[$0] < distances[$1] }) else {
			return nil
		}
		var reordered = locations
		let nearest = reordered.remove(at: nearestIndex)
		reordered.insert(nearest, at: 0)
		return (nearest, reordered)
	}

	/// Great-circle distance (haversine). Accurate enough to compare cities, with no CoreLocation dependency.
	static func distanceInKilometers(from start: Coordinate, to end: Coordinate) -> Double {
		let deltaLatitude = radians(end.latitude - start.latitude)
		let deltaLongitude = radians(end.longitude - start.longitude)
		let a = sin(deltaLatitude / 2) * sin(deltaLatitude / 2)
			+ cos(radians(start.latitude)) * cos(radians(end.latitude))
			* sin(deltaLongitude / 2) * sin(deltaLongitude / 2)
		return earthRadiusInKilometers * 2 * atan2(sqrt(a), sqrt(1 - a))
	}

	private static func radians(_ degrees: Double) -> Double {
		degrees * .pi / 180
	}
}
