import XCTest
@testable import LocationsApp

@MainActor
final class LocationsListInteractorTests: XCTestCase {
	func test_loadLocations_returnsAllItems() async throws {
		let locations = makeFourLocations()
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(result: .success(locations))
		)

		let loaded = try await sut.loadLocations()

		XCTAssertEqual(loaded.count, 4)
		XCTAssertEqual(loaded[0].name, "A")
		XCTAssertEqual(loaded[3].name, "D")
	}

	func test_loadLocations_propagatesRepositoryError() async {
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(result: .failure(APIError.transport))
		)

		do {
			_ = try await sut.loadLocations()
			XCTFail("Expected APIError.transport")
		} catch let error as APIError {
			XCTAssertEqual(error, .transport)
		} catch {
			XCTFail("Expected APIError.transport, got \(error)")
		}
	}

	func test_nearestLocation_returnsClosestLoadedLocation() async throws {
		let amsterdam = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let mumbai = Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)
		let copenhagen = Location(name: "Copenhagen", latitude: 55.67, longitude: 12.52)
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(result: .success([amsterdam, mumbai, copenhagen]))
		)

		_ = try await sut.loadLocations()
		let nearest = sut.nearestLocation(to: Coordinate(latitude: 52.37, longitude: 4.89))

		XCTAssertEqual(nearest, amsterdam)
	}

	func test_nearestLocation_beforeLoad_returnsNil() {
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(result: .success([]))
		)

		let nearest = sut.nearestLocation(to: Coordinate(latitude: 52.37, longitude: 4.89))

		XCTAssertNil(nearest)
	}

	func test_prioritizeNearest_movesClosestToFront() async throws {
		let amsterdam = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let mumbai = Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)
		let copenhagen = Location(name: "Copenhagen", latitude: 55.67, longitude: 12.52)
		let madrid = Location(name: "Madrid", latitude: 40.43, longitude: -3.74)
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(
				result: .success([amsterdam, mumbai, copenhagen, madrid])
			)
		)

		_ = try await sut.loadLocations()
		let prioritized = sut.prioritizeNearest(
			to: Coordinate(latitude: 55.68, longitude: 12.55)
		)

		XCTAssertEqual(prioritized?.nearby, copenhagen)
		XCTAssertEqual(
			prioritized?.locations,
			[copenhagen, amsterdam, mumbai, madrid]
		)
	}

	private func makeFourLocations() -> [Location] {
		[
			Location(name: "A", latitude: 1, longitude: 1),
			Location(name: "B", latitude: 2, longitude: 2),
			Location(name: "C", latitude: 3, longitude: 3),
			Location(name: "D", latitude: 4, longitude: 4)
		]
	}
}
