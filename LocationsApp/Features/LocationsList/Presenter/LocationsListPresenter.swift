import Foundation

@MainActor
final class LocationsListPresenter: LocationsListPresenterProtocol {
	private let interactor: LocationsListInteractorProtocol
	private weak var view: LocationsListViewProtocol?

	init(interactor: LocationsListInteractorProtocol, view: LocationsListViewProtocol) {
		self.interactor = interactor
		self.view = view
	}

	func viewDidLoad() {
		Task { await presentFirstPage() }
	}

	func didPullToRefresh() {
		Task { await presentFirstPage() }
	}

	func didReachEndOfList() {
		Task { await presentNextPage() }
	}

	func presentFirstPage() async {
		view?.showLoading()
		do {
			let locations = try await interactor.loadFirstPage()
			if locations.isEmpty {
				view?.showEmpty()
			} else {
				view?.show(items: locations.map(Self.map))
			}
		} catch is CancellationError {
			return
		} catch {
			view?.showError(message: "Couldn't load locations. Check your connection and try again.")
		}
	}

	func presentNextPage() async {
		guard let next = try? await interactor.loadNextPage(), !next.isEmpty else {
			return
		}
		view?.append(items: next.map(Self.map))
	}

	static func map(_ location: Location) -> LocationViewModel {
		LocationViewModel(
			title: location.name ?? "Unnamed location",
			subtitle: String(format: "%.2f, %.2f", location.latitude, location.longitude)
		)
	}
}
