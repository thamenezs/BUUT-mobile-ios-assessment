/// Composition root: the only place that knows the concrete implementations.
@MainActor
enum AppDependencies {
	static func makeLocationsListViewModel() -> LocationsListViewModel {
		let repository = DefaultLocationRepository(
			client: URLSessionHTTPClient(),
			cache: FileLocationCache()
		)
		return LocationsListViewModel(
			repository: repository,
			userLocationProvider: CoreLocationUserLocationProvider()
		)
	}
}
