import Foundation
import Testing
@testable import LocationsImproved

struct DefaultLocationRepositoryTests {
	@Test("Success returns the places and saves them to the cache")
	func successSavesCache() async throws {
		let cache = LocationCacheSpy()
		let sut = DefaultLocationRepository(client: HTTPClientStub(result: .success(Fixtures.payload)), cache: cache)

		let locations = try await sut.fetchLocations()

		#expect(locations == Fixtures.all)
		#expect(cache.savedLocations == Fixtures.all)
	}

	@Test("A network or HTTP failure falls back to the cache", arguments: [APIError.transport, .invalidResponse])
	func failureFallsBackToCache(error: APIError) async throws {
		let cache = LocationCacheSpy(stored: [Fixtures.amsterdam])
		let sut = DefaultLocationRepository(client: HTTPClientStub(result: .failure(error)), cache: cache)

		let locations = try await sut.fetchLocations()

		#expect(locations == [Fixtures.amsterdam])
	}

	@Test("A network failure without a cache throws the network error")
	func failureWithoutCacheThrows() async {
		let sut = DefaultLocationRepository(client: HTTPClientStub(result: .failure(APIError.transport)), cache: LocationCacheSpy())

		await #expect(throws: APIError.transport) {
			try await sut.fetchLocations()
		}
	}

	@Test("Invalid JSON throws a decoding error even when a cache exists")
	func invalidJSONIgnoresCache() async {
		let cache = LocationCacheSpy(stored: [Fixtures.amsterdam])
		let sut = DefaultLocationRepository(client: HTTPClientStub(result: .success(Data("{}".utf8))), cache: cache)

		await #expect(throws: APIError.decoding) {
			try await sut.fetchLocations()
		}
	}
}
