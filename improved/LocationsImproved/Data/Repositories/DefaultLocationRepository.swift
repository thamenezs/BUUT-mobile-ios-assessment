import Foundation

/// Offline policy: network first and cache the result; on a network or HTTP failure, serve the cache.
/// A decoding failure is a bug in the payload, so it is thrown even when a cache exists.
struct DefaultLocationRepository: LocationRepository {
	static let locationsURL = URL(string: "https://raw.githubusercontent.com/abnamrocoesd/assignment-ios/main/locations.json")!

	private let client: HTTPClient
	private let cache: LocationCache
	private let url: URL

	init(client: HTTPClient, cache: LocationCache, url: URL = DefaultLocationRepository.locationsURL) {
		self.client = client
		self.cache = cache
		self.url = url
	}

	func fetchLocations() async throws -> [Location] {
		let data: Data
		do {
			data = try await client.data(from: url)
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			if let cached = try? cache.load() {
				return cached
			}
			throw error
		}

		let locations = try decode(data)
		try? cache.save(locations)
		return locations
	}

	private func decode(_ data: Data) throws -> [Location] {
		do {
			return try JSONDecoder().decode(LocationsResponseDTO.self, from: data).domainLocations
		} catch {
			throw APIError.decoding
		}
	}
}
