import Foundation
import Testing
@testable import LocationsImproved

struct LocationDecodingTests {
	@Test("The real payload decodes into four places, keeping order")
	func decodesRealPayload() throws {
		let response = try JSONDecoder().decode(LocationsResponseDTO.self, from: Fixtures.payload)

		#expect(response.domainLocations == Fixtures.all)
	}

	@Test("A place without a name decodes with a nil name")
	func missingNameIsNil() throws {
		let json = Data(#"{"locations":[{"lat":40.4380638,"long":-3.7495758}]}"#.utf8)

		let locations = try JSONDecoder().decode(LocationsResponseDTO.self, from: json).domainLocations

		#expect(locations.count == 1)
		#expect(locations[0].name == nil)
		#expect(locations[0].latitude == 40.4380638)
	}
}
