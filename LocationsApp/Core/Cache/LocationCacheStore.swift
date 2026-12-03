import Foundation

protocol LocationCacheStore {
	func save(_ locations: [Location]) throws
	func load() throws -> [Location]?
}

final class FileLocationCacheStore: LocationCacheStore {
	private let fileURL: URL
	private let fileManager: FileManager

	init(fileManager: FileManager = .default, filename: String = "locations-cache.json") {
		self.fileManager = fileManager
		let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
		self.fileURL = caches.appendingPathComponent(filename)
	}

	func save(_ locations: [Location]) throws {
		let data = try JSONEncoder().encode(locations)
		try data.write(to: fileURL, options: .atomic)
	}

	func load() throws -> [Location]? {
		guard fileManager.fileExists(atPath: fileURL.path) else {
			return nil
		}
		let data = try Data(contentsOf: fileURL)
		return try JSONDecoder().decode([Location].self, from: data)
	}
}
