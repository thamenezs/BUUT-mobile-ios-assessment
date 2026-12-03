import Foundation

final class DefaultLocationRepository: LocationRepository {
	private let client: HTTPClient
	private let cache: LocationCacheStore
	private let endpoint: Endpoint

	init(client: HTTPClient, cache: LocationCacheStore, endpoint: Endpoint = .locations) {
		self.client = client
		self.cache = cache
		self.endpoint = endpoint
	}

	func fetchLocations() async throws -> [Location] {
		let data: Data
		do {
			data = try await client.request(from: endpoint)
		} catch is CancellationError {
			throw CancellationError()
		} catch let urlError as URLError where urlError.code == .cancelled {
			throw urlError
		} catch {
			if let cached = (try? cache.load()) ?? nil {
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
			return try JSONDecoder().decode(LocationsResponse.self, from: data).locations
		} catch {
			throw APIError.decoding
		}
	}
}
