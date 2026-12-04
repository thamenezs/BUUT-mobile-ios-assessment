import os
@testable import LocationsImproved

/// Records what the repository writes. The lock makes it safe to share across concurrency domains.
final class LocationCacheSpy: LocationCache {
	private let stored: OSAllocatedUnfairLock<[Location]?>

	init(stored: [Location]? = nil) {
		self.stored = OSAllocatedUnfairLock(initialState: stored)
	}

	var savedLocations: [Location]? {
		stored.withLock { $0 }
	}

	func save(_ locations: [Location]) throws {
		stored.withLock { $0 = locations }
	}

	func load() throws -> [Location]? {
		stored.withLock { $0 }
	}
}
