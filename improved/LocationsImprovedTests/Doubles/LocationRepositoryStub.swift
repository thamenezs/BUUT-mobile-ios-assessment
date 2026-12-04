@testable import LocationsImproved

struct LocationRepositoryStub: LocationRepository {
	let result: Result<[Location], any Error>

	func fetchLocations() async throws -> [Location] {
		try result.get()
	}
}
