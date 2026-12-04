import XCTest
@testable import LocationsApp

@MainActor
final class LocationsListInteractorTests: XCTestCase {
	func test_loadFirstPage_returnsOnlyPageSizeItems() async throws {
		let locations = makeFourLocations()
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(result: .success(locations)),
			pageSize: 2
		)

		let page = try await sut.loadFirstPage()

		XCTAssertEqual(page.count, 2)
		XCTAssertEqual(page[0].name, "A")
		XCTAssertEqual(page[1].name, "B")
	}

	func test_loadNextPage_returnsFollowingSlice() async throws {
		let locations = makeFourLocations()
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(result: .success(locations)),
			pageSize: 2
		)

		_ = try await sut.loadFirstPage()
		let page = try await sut.loadNextPage()

		XCTAssertEqual(page.count, 2)
		XCTAssertEqual(page[0].name, "C")
		XCTAssertEqual(page[1].name, "D")
	}

	func test_loadNextPage_afterLastPage_returnsEmpty() async throws {
		let locations = makeFourLocations()
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(result: .success(locations)),
			pageSize: 2
		)

		_ = try await sut.loadFirstPage()
		_ = try await sut.loadNextPage()
		let page = try await sut.loadNextPage()

		XCTAssertTrue(page.isEmpty)
	}

	func test_loadFirstPage_propagatesRepositoryError() async {
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(result: .failure(APIError.transport)),
			pageSize: 2
		)

		do {
			_ = try await sut.loadFirstPage()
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
			repository: LocationRepositoryStub(result: .success([amsterdam, mumbai, copenhagen])),
			pageSize: 2
		)

		_ = try await sut.loadFirstPage()
		let nearest = sut.nearestLocation(to: Coordinate(latitude: 52.37, longitude: 4.89))

		XCTAssertEqual(nearest, amsterdam)
	}

	func test_nearestLocation_beforeLoad_returnsNil() {
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(result: .success([])),
			pageSize: 2
		)

		let nearest = sut.nearestLocation(to: Coordinate(latitude: 52.37, longitude: 4.89))

		XCTAssertNil(nearest)
	}

	func test_prioritizeNearest_movesClosestToFrontAndResetsPaging() async throws {
		let amsterdam = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let mumbai = Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)
		let copenhagen = Location(name: "Copenhagen", latitude: 55.67, longitude: 12.52)
		let madrid = Location(name: "Madrid", latitude: 40.43, longitude: -3.74)
		let sut = LocationsListInteractor(
			repository: LocationRepositoryStub(
				result: .success([amsterdam, mumbai, copenhagen, madrid])
			),
			pageSize: 2
		)

		_ = try await sut.loadFirstPage()
		_ = try await sut.loadNextPage()

		let prioritized = sut.prioritizeNearest(
			to: Coordinate(latitude: 55.68, longitude: 12.55)
		)

		XCTAssertEqual(prioritized?.nearby, copenhagen)
		XCTAssertEqual(prioritized?.firstPage, [copenhagen, amsterdam])

		let next = try await sut.loadNextPage()
		XCTAssertEqual(next, [mumbai, madrid])
		XCTAssertFalse(next.contains(copenhagen))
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
