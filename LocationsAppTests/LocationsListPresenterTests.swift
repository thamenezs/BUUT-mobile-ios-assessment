import XCTest
@testable import LocationsApp

@MainActor
final class LocationsListPresenterTests: XCTestCase {
	func test_presentLocations_showsMappedItems() async {
		let location = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(locations: [location]),
			view: view,
			userLocation: UserLocationStub()
		)

		await sut.presentLocations()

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

	func test_presentLocations_showsEmpty() async {
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(locations: []),
			view: view,
			userLocation: UserLocationStub()
		)

		await sut.presentLocations()

		XCTAssertEqual(view.calls, [.loading, .empty])
	}

	func test_presentLocations_showsError() async {
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(locations: [], error: APIError.transport),
			view: view,
			userLocation: UserLocationStub()
		)

		await sut.presentLocations()

		XCTAssertEqual(
			view.calls,
			[
				.loading,
				.error("Couldn't load locations. Check your connection and try again.")
			]
		)
	}

	func test_presentLocations_whenRequestIsCancelled_doesNotShowError() async {
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: CancelledRequestInteractorStub(),
			view: view,
			userLocation: UserLocationStub()
		)

		await Task { await sut.presentLocations() }.value

		XCTAssertEqual(view.calls, [.loading])
	}

	func test_map_missingName_usesFallbackTitle() {
		let location = Location(name: nil, latitude: 40.43, longitude: -3.74)

		let viewModel = LocationsListPresenter.map(location)

		XCTAssertEqual(viewModel.title, "Unnamed location")
		XCTAssertEqual(viewModel.subtitle, "40.43, -3.74")
		XCTAssertEqual(viewModel.iconColorName, LocationsListPresenter.iconColorName(for: location))
		XCTAssertFalse(viewModel.isNearby)
	}

	func test_presentLocations_marksNearestLocationAsNearby() async {
		let amsterdam = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let mumbai = Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(locations: [amsterdam, mumbai]),
			view: view,
			userLocation: UserLocationStub(coordinate: Coordinate(latitude: 52.37, longitude: 4.89))
		)

		await sut.presentLocations()

		guard case let .show(items) = view.calls.last else {
			return XCTFail("Expected a final show call with nearby enrichment")
		}
		XCTAssertEqual(items.count, 2)
		XCTAssertTrue(items[0].isNearby)
		XCTAssertFalse(items[1].isNearby)
		XCTAssertEqual(items[0].title, "Amsterdam")
	}

	func test_presentLocations_movesNearestLocationToTop() async {
		let amsterdam = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let mumbai = Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(locations: [amsterdam, mumbai]),
			view: view,
			userLocation: UserLocationStub(coordinate: Coordinate(latitude: 19.1, longitude: 72.85))
		)

		await sut.presentLocations()

		guard case let .show(items) = view.calls.last else {
			return XCTFail("Expected a final show call with nearby enrichment")
		}
		XCTAssertEqual(items.count, 2)
		XCTAssertEqual(items[0].title, "Mumbai")
		XCTAssertTrue(items[0].isNearby)
		XCTAssertEqual(items[1].title, "Amsterdam")
		XCTAssertFalse(items[1].isNearby)
	}

	func test_presentLocations_withoutCoordinate_leavesNearbyFalse() async {
		let amsterdam = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(locations: [amsterdam]),
			view: view,
			userLocation: UserLocationStub(coordinate: nil)
		)

		await sut.presentLocations()

		XCTAssertEqual(view.calls.count, 2)
		guard case let .show(items) = view.calls.last else {
			return XCTFail("Expected show call")
		}
		XCTAssertFalse(items[0].isNearby)
	}

	func test_presentLocations_withNearby_keepsAllCitiesVisible() async {
		let locations = [
			Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83),
			Location(name: "Mumbai", latitude: 19.08, longitude: 72.81),
			Location(name: "Copenhagen", latitude: 55.67, longitude: 12.52),
			Location(name: nil, latitude: 40.43, longitude: -3.74)
		]
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: LocationsListInteractor(
				repository: LocationRepositoryStub(result: .success(locations))
			),
			view: view,
			userLocation: UserLocationStub(
				coordinate: Coordinate(latitude: 55.68, longitude: 12.55)
			)
		)

		await sut.presentLocations()

		guard case let .show(items) = view.calls.last else {
			return XCTFail("Expected show call with nearby enrichment")
		}
		let titles = items.map(\.title)
		XCTAssertEqual(items.count, 4)
		XCTAssertEqual(Set(titles).count, 4, "Duplicate titles: \(titles)")
		XCTAssertEqual(items.first?.title, "Copenhagen")
		XCTAssertEqual(items.first?.isNearby, true)
	}
}
