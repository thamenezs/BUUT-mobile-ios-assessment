import Foundation

struct Location: Codable, Equatable {
	let name: String?
	let latitude: Double
	let longitude: Double

	enum CodingKeys: String, CodingKey {
		case name
		case latitude = "lat"
		case longitude = "long"
	}
}

struct LocationsResponse: Codable, Equatable {
	let locations: [Location]
}
