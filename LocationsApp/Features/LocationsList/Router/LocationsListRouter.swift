import UIKit

enum LocationsListRouter {
	@MainActor
	static func build() -> UIViewController {
		let client = URLSessionHTTPClient()
		let cache = FileLocationCacheStore()
		let repository = DefaultLocationRepository(client: client, cache: cache)
		let interactor = LocationsListInteractor(repository: repository, pageSize: 2)
		let view = LocationsListViewController()
		let presenter = LocationsListPresenter(
			interactor: interactor,
			view: view,
			userLocation: CoreLocationUserLocationProvider(),
			loadingDelay: .seconds(2)
		)
		view.presenter = presenter
		let navigationController = UINavigationController(rootViewController: view)
		navigationController.navigationBar.prefersLargeTitles = true
		return navigationController
	}
}
