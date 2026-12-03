import Foundation

struct LocationViewModel: Equatable {
	let title: String
	let subtitle: String
}

protocol LocationsListViewProtocol: AnyObject {
	func showLoading()
	func show(items: [LocationViewModel])
	func append(items: [LocationViewModel])
	func showEmpty()
	func showError(message: String)
}

@MainActor
protocol LocationsListPresenterProtocol: AnyObject {
	func viewDidLoad()
	func viewDidDisappear()
	func didPullToRefresh()
	func didReachEndOfList()
}

protocol LocationsListInteractorProtocol: AnyObject {
	func loadFirstPage() async throws -> [Location]
	func loadNextPage() async throws -> [Location]
}
