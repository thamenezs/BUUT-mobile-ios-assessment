/// A place returned by the locations endpoint. `name` is optional in the payload.
struct Location: Hashable, Identifiable, Sendable {
	let name: String?
	let latitude: Double
	let longitude: Double

	/// The payload has no identifier, so the coordinate pair identifies a place.
	var id: String {
		"\(latitude),\(longitude)"
	}

	var coordinate: Coordinate {
		Coordinate(latitude: latitude, longitude: longitude)
	}
}
