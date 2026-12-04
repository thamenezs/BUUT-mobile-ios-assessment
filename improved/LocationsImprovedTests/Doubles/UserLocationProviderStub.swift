@testable import LocationsImproved

@MainActor
final class UserLocationProviderStub: UserLocationProvider {
	private let coordinate: Coordinate?

	init(coordinate: Coordinate? = nil) {
		self.coordinate = coordinate
	}

	func currentCoordinate() async -> Coordinate? {
		coordinate
	}
}
