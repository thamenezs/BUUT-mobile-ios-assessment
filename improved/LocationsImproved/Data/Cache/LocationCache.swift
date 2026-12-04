protocol LocationCache: Sendable {
	func save(_ locations: [Location]) throws
	func load() throws -> [Location]?
}
