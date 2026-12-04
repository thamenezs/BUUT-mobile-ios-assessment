import CoreLocation
import Foundation

@MainActor
final class LocationsListInteractor: LocationsListInteractorProtocol {
	private let repository: LocationRepository
	private let pageSize: Int
	private var allLocations: [Location] = []
	private var page = 0

	init(repository: LocationRepository, pageSize: Int = 2) {
		self.repository = repository
		self.pageSize = pageSize
	}

	func loadFirstPage() async throws -> [Location] {
		allLocations = try await repository.fetchLocations()
		page = 0
		return slice(for: page)
	}

	func loadNextPage() async throws -> [Location] {
		guard !allLocations.isEmpty else {
			return []
		}
		page += 1
		return slice(for: page)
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

	func prioritizeNearest(to coordinate: Coordinate) -> (nearby: Location, firstPage: [Location])? {
		guard let nearby = nearestLocation(to: coordinate) else {
			return nil
		}
		allLocations.removeAll { $0 == nearby }
		allLocations.insert(nearby, at: 0)
		page = 0
		return (nearby, slice(for: 0))
	}

	private func slice(for page: Int) -> [Location] {
		let start = page * pageSize
		guard start < allLocations.count else {
			return []
		}
		let end = min(start + pageSize, allLocations.count)
		return Array(allLocations[start..<end])
	}
}
