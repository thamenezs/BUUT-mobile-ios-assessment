import Foundation
@testable import LocationsApp

final class LocationRepositoryStub: LocationRepository {
	var result: Result<[Location], Error>

	init(result: Result<[Location], Error>) {
		self.result = result
	}

	func fetchLocations() async throws -> [Location] {
		try result.get()
	}
}

@MainActor
final class InteractorStub: LocationsListInteractorProtocol {
	private var locations: [Location]
	var error: Error?

	init(locations: [Location], error: Error? = nil) {
		self.locations = locations
		self.error = error
	}

	func loadLocations() async throws -> [Location] {
		if let error {
			throw error
		}
		return locations
	}

	func nearestLocation(to coordinate: Coordinate) -> Location? {
		guard !locations.isEmpty else {
			return nil
		}
		return locations.min { lhs, rhs in
			let left = hypot(lhs.latitude - coordinate.latitude, lhs.longitude - coordinate.longitude)
			let right = hypot(rhs.latitude - coordinate.latitude, rhs.longitude - coordinate.longitude)
			return left < right
		}
	}

	func prioritizeNearest(to coordinate: Coordinate) -> (nearby: Location, locations: [Location])? {
		guard let nearby = nearestLocation(to: coordinate) else {
			return nil
		}
		locations.removeAll { $0 == nearby }
		locations.insert(nearby, at: 0)
		return (nearby, locations)
	}
}

/// Simulates the load being cancelled mid-request: cancels the calling task, then throws what URLSession throws.
@MainActor
final class CancelledRequestInteractorStub: LocationsListInteractorProtocol {
	func loadLocations() async throws -> [Location] {
		withUnsafeCurrentTask { $0?.cancel() }
		throw URLError(.cancelled)
	}

	func nearestLocation(to coordinate: Coordinate) -> Location? {
		nil
	}

	func prioritizeNearest(to coordinate: Coordinate) -> (nearby: Location, locations: [Location])? {
		nil
	}
}

final class UserLocationStub: UserLocationProviding {
	var coordinate: Coordinate?

	init(coordinate: Coordinate? = nil) {
		self.coordinate = coordinate
	}

	func currentCoordinate() async -> Coordinate? {
		coordinate
	}
}

final class ViewSpy: LocationsListViewProtocol {
	enum Call: Equatable {
		case loading
		case show([LocationViewModel])
		case empty
		case error(String)
	}

	private(set) var calls: [Call] = []

	func showLoading() {
		calls.append(.loading)
	}

	func show(items: [LocationViewModel]) {
		calls.append(.show(items))
	}

	func showEmpty() {
		calls.append(.empty)
	}

	func showError(message: String) {
		calls.append(.error(message))
	}
}
