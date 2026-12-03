import XCTest
@testable import LocationsApp

final class HTTPClientStub: HTTPClient {
	var result: Result<Data, Error>

	init(result: Result<Data, Error>) {
		self.result = result
	}

	func request(from endpoint: Endpoint) async throws -> Data {
		try result.get()
	}
}

final class CacheStoreSpy: LocationCacheStore {
	private(set) var stored: [Location]?
	private(set) var saveCount = 0

	init(preloaded: [Location]? = nil) {
		self.stored = preloaded
	}

	func save(_ locations: [Location]) throws {
		stored = locations
		saveCount += 1
	}

	func load() throws -> [Location]? {
		stored
	}
}

final class DefaultLocationRepositoryTests: XCTestCase {
	func test_fetch_onSuccess_returnsLocationsAndSavesCache() async throws {
		let json = Data("""
		{"locations":[{"name":"Amsterdam","lat":52.35,"long":4.83}]}
		""".utf8)
		let cache = CacheStoreSpy()
		let sut = DefaultLocationRepository(
			client: HTTPClientStub(result: .success(json)),
			cache: cache
		)

		let locations = try await sut.fetchLocations()

		XCTAssertEqual(locations.count, 1)
		XCTAssertEqual(locations.first?.name, "Amsterdam")
		XCTAssertEqual(cache.saveCount, 1)
		XCTAssertEqual(cache.stored, locations)
	}

	func test_fetch_onNetworkFailure_returnsCachedLocations() async throws {
		let cached = [
			Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)
		]
		let cache = CacheStoreSpy(preloaded: cached)
		let sut = DefaultLocationRepository(
			client: HTTPClientStub(result: .failure(APIError.transport)),
			cache: cache
		)

		let locations = try await sut.fetchLocations()

		XCTAssertEqual(locations, cached)
		XCTAssertEqual(cache.saveCount, 0)
	}

	func test_fetch_onFailureWithoutCache_throws() async {
		let cache = CacheStoreSpy()
		let sut = DefaultLocationRepository(
			client: HTTPClientStub(result: .failure(APIError.transport)),
			cache: cache
		)

		do {
			_ = try await sut.fetchLocations()
			XCTFail("Expected APIError.transport")
		} catch let error as APIError {
			XCTAssertEqual(error, .transport)
		} catch {
			XCTFail("Expected APIError.transport, got \(error)")
		}
	}

	func test_fetch_onInvalidJSON_withoutCache_throwsDecoding() async {
		let cache = CacheStoreSpy()
		let sut = DefaultLocationRepository(
			client: HTTPClientStub(result: .success(Data("not-json".utf8))),
			cache: cache
		)

		do {
			_ = try await sut.fetchLocations()
			XCTFail("Expected APIError.decoding")
		} catch let error as APIError {
			XCTAssertEqual(error, .decoding)
		} catch {
			XCTFail("Expected APIError.decoding, got \(error)")
		}
	}

	func test_fetch_onInvalidJSON_withCache_stillThrowsDecoding() async {
		let cache = CacheStoreSpy(preloaded: [
			Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)
		])
		let sut = DefaultLocationRepository(
			client: HTTPClientStub(result: .success(Data("not-json".utf8))),
			cache: cache
		)

		do {
			_ = try await sut.fetchLocations()
			XCTFail("Expected APIError.decoding")
		} catch let error as APIError {
			XCTAssertEqual(error, .decoding)
		} catch {
			XCTFail("Expected APIError.decoding, got \(error)")
		}
	}
}

