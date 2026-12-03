import Foundation

protocol LocationRepository {
	func fetchLocations() async throws -> [Location]
}
