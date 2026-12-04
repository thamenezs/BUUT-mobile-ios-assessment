import XCTest
@testable import LocationsApp

@MainActor
final class LocationsListRouterTests: XCTestCase {
	func test_build_returnsNavigationControllerWithListRoot() {
		let root = LocationsListRouter.build()

		guard let navigationController = root as? UINavigationController else {
			XCTFail("Expected UINavigationController, got \(type(of: root))")
			return
		}

		XCTAssertNotNil(navigationController.view)
		XCTAssertTrue(
			navigationController.viewControllers.first is LocationsListViewController
		)
	}
}
