import Foundation

/// Stores the last successful response as JSON in the Caches directory.
struct FileLocationCache: LocationCache {
	private let fileURL: URL

	init(fileURL: URL = .cachesDirectory.appending(path: "locations-cache.json")) {
		self.fileURL = fileURL
	}

	func save(_ locations: [Location]) throws {
		let data = try JSONEncoder().encode(LocationsResponseDTO(locations: locations))
		try data.write(to: fileURL, options: .atomic)
	}

	func load() throws -> [Location]? {
		guard FileManager.default.fileExists(atPath: fileURL.path()) else {
			return nil
		}
		let data = try Data(contentsOf: fileURL)
		return try JSONDecoder().decode(LocationsResponseDTO.self, from: data).domainLocations
	}
}
