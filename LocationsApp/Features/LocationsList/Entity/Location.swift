import Foundation

struct Location: Decodable, Equatable {
	let name: String?
	let latitude: Double
	let longitude: Double

	enum CodingKeys: String, CodingKey {
		case name
		case latitude = "lat"
		case longitude = "long"
	}
}

struct LocationsResponse: Decodable, Equatable {
	let locations: [Location]
}
