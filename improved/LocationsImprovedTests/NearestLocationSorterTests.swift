import Testing
@testable import LocationsImproved

struct NearestLocationSorterTests {
	@Test("The nearest place moves to the front; the others keep their order")
	func nearestMovesToFront() throws {
		let nearCopenhagen = Coordinate(latitude: 55.68, longitude: 12.57)

		let result = try #require(NearestLocationSorter.prioritizingNearest(in: Fixtures.all, to: nearCopenhagen))

		#expect(result.nearest == Fixtures.copenhagen)
		#expect(result.locations == [Fixtures.copenhagen, Fixtures.amsterdam, Fixtures.mumbai, Fixtures.unnamed])
	}

	@Test("An empty list has no nearest place")
	func emptyListReturnsNil() {
		#expect(NearestLocationSorter.prioritizingNearest(in: [], to: Coordinate(latitude: 0, longitude: 0)) == nil)
	}

	@Test("Distance between Amsterdam and Copenhagen is about 620 km")
	func haversineDistance() {
		let distance = NearestLocationSorter.distanceInKilometers(
			from: Fixtures.amsterdam.coordinate,
			to: Fixtures.copenhagen.coordinate
		)

		#expect((600...640).contains(distance))
	}
}
