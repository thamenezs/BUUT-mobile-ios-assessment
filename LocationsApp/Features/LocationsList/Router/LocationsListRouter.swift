import UIKit

enum LocationsListRouter {
	static func build() -> UIViewController {
		let viewController = LocationsListViewController()
		let navigationController = UINavigationController(rootViewController: viewController)
		navigationController.navigationBar.prefersLargeTitles = true
		return navigationController
	}
}
