import XCTest
@testable import LocationsApp

@MainActor
final class LocationsListPresenterTests: XCTestCase {
	func test_presentFirstPage_showsMappedItems() async {
		let location = Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(pages: [[location]]),
			view: view
		)

		await sut.presentFirstPage()

		XCTAssertEqual(
			view.calls,
			[
				.loading,
				.show([LocationViewModel(title: "Amsterdam", subtitle: "52.35, 4.83")])
			]
		)
	}

	func test_presentFirstPage_showsEmpty() async {
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(pages: [[]]),
			view: view
		)

		await sut.presentFirstPage()

		XCTAssertEqual(view.calls, [.loading, .empty])
	}

	func test_presentFirstPage_showsError() async {
		let view = ViewSpy()
		let sut = LocationsListPresenter(
			interactor: InteractorStub(pages: [], error: APIError.transport),
			view: view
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
			view: view
		)

		await sut.presentFirstPage()
		await sut.presentNextPage()

		XCTAssertEqual(
			view.calls.last,
			.append([LocationViewModel(title: "Mumbai", subtitle: "19.08, 72.81")])
		)
	}

	func test_map_missingName_usesFallbackTitle() {
		let location = Location(name: nil, latitude: 40.43, longitude: -3.74)

		let viewModel = LocationsListPresenter.map(location)

		XCTAssertEqual(viewModel.title, "Unnamed location")
		XCTAssertEqual(viewModel.subtitle, "40.43, -3.74")
	}
}
