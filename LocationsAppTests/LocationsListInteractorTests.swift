import XCTest
@testable import LocationsApp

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

	private func makeFourLocations() -> [Location] {
		[
			Location(name: "A", latitude: 1, longitude: 1),
			Location(name: "B", latitude: 2, longitude: 2),
			Location(name: "C", latitude: 3, longitude: 3),
			Location(name: "D", latitude: 4, longitude: 4)
		]
	}
}
