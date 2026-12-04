import Foundation

protocol HTTPClient {
	func request(from endpoint: Endpoint) async throws -> Data
}
