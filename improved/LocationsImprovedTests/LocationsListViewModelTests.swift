import Foundation
import Testing
@testable import LocationsImproved

@MainActor
struct LocationsListViewModelTests {
	@Test("Loaded places become rows in their original order, with no badge")
	func loadShowsRows() async {
		let sut = makeSUT(result: .success([Fixtures.amsterdam, Fixtures.unnamed]))

		await sut.load()
		await sut.nearestTask?.value

		#expect(sut.state == .loaded([
			LocationRowModel(location: Fixtures.amsterdam, isNearby: false),
			LocationRowModel(location: Fixtures.unnamed, isNearby: false),
		]))
	}

	@Test("A place without a name uses the fallback title and a 2-decimal subtitle")
	func rowMapping() {
		let row = LocationRowModel(location: Fixtures.unnamed, isNearby: false)

		#expect(row.title == "Unnamed location")
		#expect(row.subtitle == "40.44, -3.75")
	}

	@Test("An empty response shows the empty state")
	func emptyState() async {
		let sut = makeSUT(result: .success([]))

		await sut.load()

		#expect(sut.state == .empty)
	}

	@Test("A failure shows the error message")
	func errorState() async {
		let sut = makeSUT(result: .failure(APIError.transport))

		await sut.load()

		#expect(sut.state == .failed(LocationsListViewModel.errorMessage))
	}

	@Test("A cancelled load never shows the error state")
	func cancelledLoadShowsNoError() async {
		let sut = makeSUT(result: .failure(CancellationError()))

		await sut.load()

		#expect(sut.state == .loading)
	}

	@Test("With a position, the nearest place moves to the top and is flagged Near you")
	func nearestIsHighlighted() async {
		let sut = makeSUT(
			result: .success(Fixtures.all),
			coordinate: Coordinate(latitude: 55.68, longitude: 12.57)
		)

		await sut.load()
		await sut.nearestTask?.value

		#expect(sut.state == .loaded([
			LocationRowModel(location: Fixtures.copenhagen, isNearby: true),
			LocationRowModel(location: Fixtures.amsterdam, isNearby: false),
			LocationRowModel(location: Fixtures.mumbai, isNearby: false),
			LocationRowModel(location: Fixtures.unnamed, isNearby: false),
		]))
	}

	@Test("Without a position (denied, timeout) the list stays as loaded")
	func noPositionKeepsOrder() async {
		let sut = makeSUT(result: .success(Fixtures.all), coordinate: nil)

		await sut.load()
		await sut.nearestTask?.value

		#expect(sut.state == .loaded(Fixtures.all.map { LocationRowModel(location: $0, isNearby: false) }))
	}

	private func makeSUT(
		result: Result<[Location], any Error>,
		coordinate: Coordinate? = nil
	) -> LocationsListViewModel {
		LocationsListViewModel(
			repository: LocationRepositoryStub(result: result),
			userLocationProvider: UserLocationProviderStub(coordinate: coordinate)
		)
	}
}
