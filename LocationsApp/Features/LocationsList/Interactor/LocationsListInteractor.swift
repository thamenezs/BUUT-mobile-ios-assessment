import CoreLocation
import Foundation

@MainActor
final class LocationsListInteractor: LocationsListInteractorProtocol {
	private let repository: LocationRepository
	private var allLocations: [Location] = []

	init(repository: LocationRepository) {
		self.repository = repository
	}

	func loadLocations() async throws -> [Location] {
		allLocations = try await repository.fetchLocations()
		return allLocations
	}

	func nearestLocation(to coordinate: Coordinate) -> Location? {
		guard !allLocations.isEmpty else {
			return nil
		}
		let userLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
		return allLocations.min { lhs, rhs in
			let left = CLLocation(latitude: lhs.latitude, longitude: lhs.longitude)
			let right = CLLocation(latitude: rhs.latitude, longitude: rhs.longitude)
			return userLocation.distance(from: left) < userLocation.distance(from: right)
		}
	}

	func prioritizeNearest(to coordinate: Coordinate) -> (nearby: Location, locations: [Location])? {
		guard let nearby = nearestLocation(to: coordinate) else {
			return nil
		}
		allLocations.removeAll { $0 == nearby }
		allLocations.insert(nearby, at: 0)
		return (nearby, allLocations)
	}
}
