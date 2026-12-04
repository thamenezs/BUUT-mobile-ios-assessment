import Observation

/// Drives the list screen. Depends only on Domain abstractions, so it is tested with stubs.
@MainActor
@Observable
final class LocationsListViewModel {
	static let errorMessage = "Couldn't load locations. Check your connection and try again."

	private(set) var state: LocationsListState = .loading
	/// Reorders the list once a position arrives. Kept separate so pull to refresh ends as soon as the list is shown.
	private(set) var nearestTask: Task<Void, Never>?

	private let repository: LocationRepository
	private let userLocationProvider: UserLocationProvider

	init(repository: LocationRepository, userLocationProvider: UserLocationProvider) {
		self.repository = repository
		self.userLocationProvider = userLocationProvider
	}

	/// Loads the list, then highlights the nearest place in the background.
	/// A list already on screen stays visible while it reloads (pull to refresh).
	func load() async {
		nearestTask?.cancel()
		if case .loaded = state {} else {
			state = .loading
		}

		do {
			let locations = try await repository.fetchLocations()
			try Task.checkCancellation()
			guard !locations.isEmpty else {
				state = .empty
				return
			}
			state = .loaded(locations.map { LocationRowModel(location: $0, isNearby: false) })
			nearestTask = Task { [weak self] in
				await self?.highlightNearest(in: locations)
			}
		} catch {
			// A cancelled load (view gone, newer refresh) is not a failure the user should see.
			guard !Task.isCancelled, !(error is CancellationError) else {
				return
			}
			state = .failed(Self.errorMessage)
		}
	}

	private func highlightNearest(in locations: [Location]) async {
		guard
			let coordinate = await userLocationProvider.currentCoordinate(),
			!Task.isCancelled,
			let result = NearestLocationSorter.prioritizingNearest(in: locations, to: coordinate)
		else {
			return
		}
		state = .loaded(result.locations.map {
			LocationRowModel(location: $0, isNearby: $0.id == result.nearest.id)
		})
	}
}
