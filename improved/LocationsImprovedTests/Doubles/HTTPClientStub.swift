import Foundation
@testable import LocationsImproved

struct HTTPClientStub: HTTPClient {
	let result: Result<Data, any Error>

	func data(from url: URL) async throws -> Data {
		try result.get()
	}
}
