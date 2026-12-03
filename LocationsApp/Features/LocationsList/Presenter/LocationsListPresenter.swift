import Foundation

@MainActor
final class LocationsListPresenter: LocationsListPresenterProtocol {
	private let interactor: LocationsListInteractorProtocol
	private weak var view: LocationsListViewProtocol?
	private let loadingDelay: Duration
	private var loadTask: Task<Void, Never>?
	private var isLoadingNextPage = false

	init(
		interactor: LocationsListInteractorProtocol,
		view: LocationsListViewProtocol,
		loadingDelay: Duration = .zero
	) {
		self.interactor = interactor
		self.view = view
		self.loadingDelay = loadingDelay
	}

	func viewDidLoad() {
		loadTask?.cancel()
		loadTask = Task { await presentFirstPage() }
	}

	func viewDidDisappear() {
		loadTask?.cancel()
	}

	func didPullToRefresh() {
		loadTask?.cancel()
		loadTask = Task { await presentFirstPage() }
	}

	func didReachEndOfList() {
		Task { await presentNextPage() }
	}

	func presentFirstPage() async {
		view?.showLoading()
		do {
			try await Task.sleep(for: loadingDelay)
			try Task.checkCancellation()
			let locations = try await interactor.loadFirstPage()
			try Task.checkCancellation()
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
		guard !isLoadingNextPage else {
			return
		}
		isLoadingNextPage = true
		defer { isLoadingNextPage = false }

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
