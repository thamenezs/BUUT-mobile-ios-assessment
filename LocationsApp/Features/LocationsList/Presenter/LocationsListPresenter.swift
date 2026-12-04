import Foundation

@MainActor
final class LocationsListPresenter: LocationsListPresenterProtocol {
	private static let brandIconColors = ["BrandPurple", "BrandPink", "BrandCyan", "BrandYellow"]

	private let interactor: LocationsListInteractorProtocol
	private let userLocation: UserLocationProviding
	private weak var view: LocationsListViewProtocol?
	private let loadingDelay: Duration
	private var loadTask: Task<Void, Never>?
	private var nextPageTask: Task<Void, Never>?
	private var isLoadingNextPage = false
	private var listEpoch = 0
	private var displayedLocations: [Location] = []
	private var nearbyLocation: Location?

	init(
		interactor: LocationsListInteractorProtocol,
		view: LocationsListViewProtocol,
		userLocation: UserLocationProviding,
		loadingDelay: Duration = .zero
	) {
		self.interactor = interactor
		self.view = view
		self.userLocation = userLocation
		self.loadingDelay = loadingDelay
	}

	func viewDidLoad() {
		cancelInFlightWork()
		loadTask = Task { await presentFirstPage() }
	}

	func viewDidDisappear() {
		cancelInFlightWork()
	}

	func didPullToRefresh() {
		cancelInFlightWork()
		loadTask = Task { await presentFirstPage() }
	}

	func didReachEndOfList() {
		nextPageTask?.cancel()
		nextPageTask = Task { await presentNextPage() }
	}

	func presentFirstPage() async {
		view?.showLoading()
		nearbyLocation = nil
		displayedLocations = []
		listEpoch += 1
		do {
			try await Task.sleep(for: loadingDelay)
			try Task.checkCancellation()
			let locations = try await interactor.loadFirstPage()
			try Task.checkCancellation()
			if locations.isEmpty {
				view?.showEmpty()
			} else {
				displayedLocations = locations
				view?.show(items: mapDisplayed())
				await enrichNearbyIfNeeded()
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
		let epoch = listEpoch
		isLoadingNextPage = true
		defer { isLoadingNextPage = false }

		guard let next = try? await interactor.loadNextPage(), !next.isEmpty else {
			return
		}
		guard !Task.isCancelled, epoch == listEpoch else {
			return
		}
		displayedLocations.append(contentsOf: next)
		view?.append(items: next.map { Self.map($0, isNearby: isNearby($0)) })
	}

	static func map(_ location: Location, isNearby: Bool = false) -> LocationViewModel {
		LocationViewModel(
			title: location.name ?? "Unnamed location",
			subtitle: String(format: "%.2f, %.2f", location.latitude, location.longitude),
			iconColorName: iconColorName(for: location),
			isNearby: isNearby
		)
	}

	static func iconColorName(for location: Location) -> String {
		let hash = location.latitude.bitPattern &+ location.longitude.bitPattern
		let index = Int(hash % UInt64(brandIconColors.count))
		return brandIconColors[index]
	}

	private func enrichNearbyIfNeeded() async {
		guard let coordinate = await userLocation.currentCoordinate() else {
			return
		}
		guard !Task.isCancelled else {
			return
		}

		nextPageTask?.cancel()
		isLoadingNextPage = false
		listEpoch += 1

		guard let prioritized = interactor.prioritizeNearest(to: coordinate) else {
			return
		}
		nearbyLocation = prioritized.nearby
		displayedLocations = prioritized.firstPage
		view?.show(items: mapDisplayed())
	}

	private func mapDisplayed() -> [LocationViewModel] {
		displayedLocations.map { Self.map($0, isNearby: isNearby($0)) }
	}

	private func isNearby(_ location: Location) -> Bool {
		location == nearbyLocation
	}

	private func cancelInFlightWork() {
		loadTask?.cancel()
		nextPageTask?.cancel()
	}
}
