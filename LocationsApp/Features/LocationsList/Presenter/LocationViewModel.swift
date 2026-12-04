import Foundation

struct LocationViewModel: Equatable {
	let title: String
	let subtitle: String
	let iconColorName: String
	let isNearby: Bool
}

protocol LocationsListViewProtocol: AnyObject {
	func showLoading()
	func show(items: [LocationViewModel])
	func showEmpty()
	func showError(message: String)
}

@MainActor
protocol LocationsListPresenterProtocol: AnyObject {
	func viewDidLoad()
	func viewDidDisappear()
	func didPullToRefresh()
}

@MainActor
protocol LocationsListInteractorProtocol: AnyObject {
	func loadLocations() async throws -> [Location]
	func nearestLocation(to coordinate: Coordinate) -> Location?
	func prioritizeNearest(to coordinate: Coordinate) -> (nearby: Location, locations: [Location])?
}
