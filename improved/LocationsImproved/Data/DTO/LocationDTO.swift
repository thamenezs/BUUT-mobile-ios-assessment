/// Wire format of one place: `{ "name"?: String, "lat": Double, "long": Double }`.
struct LocationDTO: Codable, Sendable {
	let name: String?
	let lat: Double
	let long: Double

	init(_ location: Location) {
		name = location.name
		lat = location.latitude
		long = location.longitude
	}

	var domain: Location {
		Location(name: name, latitude: lat, longitude: long)
	}
}
