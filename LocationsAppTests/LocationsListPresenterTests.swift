import XCTest
@testable import LocationsApp

@MainActor
final class LocationsListPresenterTests: XCTestCase {
	func test_presentFirstPage_showsMappedItems() async {
		let location = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(pages: [[location]]),
			view: view,
			userLocation: UserLocationStub()
		)

		await sut.presentFirstPage()

		XCTAssertEqual(
			view.calls,
			[
				.loading,
				.show([
					LocationViewModel(
						title: "Amsterdam",
						subtitle: "52.35, 4.83",
						iconColorName: LocationsListPresenter.iconColorName(for: location),
						isNearby: false
					)
				])
			]
		)
	}

	func test_presentFirstPage_showsEmpty() async {
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(pages: [[]]),
			view: view,
			userLocation: UserLocationStub()
		)

		await sut.presentFirstPage()

		XCTAssertEqual(view.calls, [.loading, .empty])
	}

	func test_presentFirstPage_showsError() async {
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(pages: [], error: APIError.transport),
			view: view,
			userLocation: UserLocationStub()
		)

		await sut.presentFirstPage()

		XCTAssertEqual(
			view.calls,
			[
				.loading,
				.error("Couldn't load locations. Check your connection and try again.")
			]
		)
	}

	func test_presentNextPage_appendsItems() async {
		let first = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let second = Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(pages: [[first], [second]]),
			view: view,
			userLocation: UserLocationStub()
		)

		await sut.presentFirstPage()
		await sut.presentNextPage()

		XCTAssertEqual(
			view.calls.last,
			.append([
				LocationViewModel(
					title: "Mumbai",
					subtitle: "19.08, 72.81",
					iconColorName: LocationsListPresenter.iconColorName(for: second),
					isNearby: false
				)
			])
		)
	}

	func test_map_missingName_usesFallbackTitle() {
		let location = Location(name: nil, latitude: 40.43, longitude: -3.74)

		let viewModel = LocationsListPresenter.map(location)

		XCTAssertEqual(viewModel.title, "Unnamed location")
		XCTAssertEqual(viewModel.subtitle, "40.43, -3.74")
		XCTAssertEqual(viewModel.iconColorName, LocationsListPresenter.iconColorName(for: location))
		XCTAssertFalse(viewModel.isNearby)
	}

	func test_presentFirstPage_marksNearestLocationAsNearby() async {
		let amsterdam = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let mumbai = Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(pages: [[amsterdam, mumbai]]),
			view: view,
			userLocation: UserLocationStub(coordinate: Coordinate(latitude: 52.37, longitude: 4.89))
		)

		await sut.presentFirstPage()

		guard case let .show(items) = view.calls.last else {
			return XCTFail("Expected a final show call with nearby enrichment")
		}
		XCTAssertEqual(items.count, 2)
		XCTAssertTrue(items[0].isNearby)
		XCTAssertFalse(items[1].isNearby)
		XCTAssertEqual(items[0].title, "Amsterdam")
	}

	func test_presentFirstPage_movesNearestLocationToTop() async {
		let amsterdam = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let mumbai = Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(pages: [[amsterdam, mumbai]]),
			view: view,
			userLocation: UserLocationStub(coordinate: Coordinate(latitude: 19.1, longitude: 72.85))
		)

		await sut.presentFirstPage()

		guard case let .show(items) = view.calls.last else {
			return XCTFail("Expected a final show call with nearby enrichment")
		}
		XCTAssertEqual(items.count, 2)
		XCTAssertEqual(items[0].title, "Mumbai")
		XCTAssertTrue(items[0].isNearby)
		XCTAssertEqual(items[1].title, "Amsterdam")
		XCTAssertFalse(items[1].isNearby)
	}

	func test_presentFirstPage_withoutCoordinate_leavesNearbyFalse() async {
		let amsterdam = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(pages: [[amsterdam]]),
			view: view,
			userLocation: UserLocationStub(coordinate: nil)
		)

		await sut.presentFirstPage()

		XCTAssertEqual(view.calls.count, 2)
		guard case let .show(items) = view.calls.last else {
			return XCTFail("Expected show call")
		}
		XCTAssertFalse(items[0].isNearby)
	}

	func test_nearbyEnrichment_racingPagination_keepsUniqueRows_forAllCities() async {
		let cities: [(coordinate: Coordinate, expectedTitle: String)] = [
			(Coordinate(latitude: 52.37, longitude: 4.89), "Amsterdam"),
			(Coordinate(latitude: 19.1, longitude: 72.85), "Mumbai"),
			(Coordinate(latitude: 55.68, longitude: 12.55), "Copenhagen"),
			(Coordinate(latitude: 40.44, longitude: -3.75), "Unnamed location")
		]

		for city in cities {
			await assertNoDuplicatesWhenNearbyRacesPagination(
				coordinate: city.coordinate,
				expectedNearbyTitle: city.expectedTitle
			)
		}
	}

	private func assertNoDuplicatesWhenNearbyRacesPagination(
		coordinate: Coordinate,
		expectedNearbyTitle: String
	) async {
		let locations = Self.sampleLocations
		let interactor = GateablePagingInteractor(locations: locations, pageSize: 2)
		interactor.shouldGateNextPage = true
		let view = ViewSpy()
		let userLocation = GatedUserLocationStub(coordinate: coordinate)
		let sut = LocationsListPresenter(
			interactor: interactor,
			view: view,
			userLocation: userLocation
		)

		let firstPageTask = Task { await sut.presentFirstPage() }
		await userLocation.waitUntilRequested()

		sut.didReachEndOfList()
		let start = DispatchTime.now()
		while interactor.loadNextPageCallCount < 1 {
			let elapsed = DispatchTime.now().uptimeNanoseconds - start.uptimeNanoseconds
			XCTAssertLessThan(elapsed, 1_000_000_000, "Timed out waiting for gated loadNextPage")
			await Task.yield()
		}

		userLocation.release()
		await firstPageTask.value

		interactor.resumeNextPage()
		await Task.yield()

		await sut.presentNextPage()

		let items = Self.collapsedItems(from: view)
		let titles = items.map(\.title)
		XCTAssertEqual(items.count, 4, "Expected 4 rows for \(expectedNearbyTitle)")
		XCTAssertEqual(Set(titles).count, 4, "Duplicate titles for \(expectedNearbyTitle): \(titles)")
		XCTAssertEqual(items.first?.title, expectedNearbyTitle)
		XCTAssertEqual(items.first?.isNearby, true)
	}

	private static var sampleLocations: [Location] {
		[
			Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83),
			Location(name: "Mumbai", latitude: 19.08, longitude: 72.81),
			Location(name: "Copenhagen", latitude: 55.67, longitude: 12.52),
			Location(name: nil, latitude: 40.43, longitude: -3.74)
		]
	}

	private static func collapsedItems(from view: ViewSpy) -> [LocationViewModel] {
		var items: [LocationViewModel] = []
		for call in view.calls {
			switch call {
			case let .show(shown):
				items = shown
			case let .append(appended):
				items.append(contentsOf: appended)
			case .loading, .empty, .error:
				break
			}
		}
		return items
	}
}
