import XCTest
@testable import LocationsApp

final class LocationDecodingTests: XCTestCase {
	func test_decode_realPayload_keepsMissingNameAsNil() throws {
		let json = """
		{"locations":[
			{"name":"Amsterdam","lat":52.3547498,"long":4.8339215},
			{"name":"Mumbai","lat":19.0823998,"long":72.8111468},
			{"name":"Copenhagen","lat":55.6713442,"long":12.523785},
			{"lat":40.4380638,"long":-3.7495758}
		]}
		""".data(using: .utf8)!

		let response = try JSONDecoder().decode(LocationsResponse.self, from: json)

		XCTAssertEqual(response.locations.count, 4)
		XCTAssertEqual(response.locations[0].name, "Amsterdam")
		XCTAssertEqual(response.locations[0].latitude, 52.3547498, accuracy: 0.0001)
		XCTAssertEqual(response.locations[0].longitude, 4.8339215, accuracy: 0.0001)
		XCTAssertNil(response.locations[3].name)
		XCTAssertEqual(response.locations[3].latitude, 40.4380638, accuracy: 0.0001)
		XCTAssertEqual(response.locations[3].longitude, -3.7495758, accuracy: 0.0001)
	}

	func test_decode_itemWithoutName_setsNameToNil() throws {
		let json = """
		{"locations":[{"lat":40.4380638,"long":-3.7495758}]}
		""".data(using: .utf8)!

		let response = try JSONDecoder().decode(LocationsResponse.self, from: json)

		XCTAssertEqual(response.locations.count, 1)
		XCTAssertNil(response.locations[0].name)
		XCTAssertEqual(response.locations[0].latitude, 40.4380638, accuracy: 0.0001)
		XCTAssertEqual(response.locations[0].longitude, -3.7495758, accuracy: 0.0001)
	}
}
