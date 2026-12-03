import Foundation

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

	private func slice(for page: Int) -> [Location] {
		let start = page * pageSize
		guard start < allLocations.count else {
			return []
		}
		let end = min(start + pageSize, allLocations.count)
		return Array(allLocations[start..<end])
	}
}
