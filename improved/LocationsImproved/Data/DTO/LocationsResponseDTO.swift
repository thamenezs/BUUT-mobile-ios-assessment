/// Wire format of the endpoint (and of the cache file): `{ "locations": [...] }`.
struct LocationsResponseDTO: Codable, Sendable {
	let locations: [LocationDTO]

	init(locations: [Location]) {
		self.locations = locations.map(LocationDTO.init)
	}

	var domainLocations: [Location] {
		locations.map(\.domain)
	}
}
