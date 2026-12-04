/// Source of locations for the list. The Data layer decides where they come from (network, cache).
protocol LocationRepository: Sendable {
	func fetchLocations() async throws -> [Location]
}
