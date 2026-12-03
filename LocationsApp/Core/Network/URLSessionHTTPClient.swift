import Foundation

final class URLSessionHTTPClient: HTTPClient {
	private let session: URLSession

	init(session: URLSession = .shared) {
		self.session = session
	}

	func request(from endpoint: Endpoint) async throws -> Data {
		do {
			let (data, response) = try await session.data(from: endpoint.url)
			guard
				let http = response as? HTTPURLResponse,
				(200..<300).contains(http.statusCode)
			else {
				throw APIError.invalidResponse
			}
			return data
		} catch let error as APIError {
			throw error
		} catch is CancellationError {
			throw CancellationError()
		} catch let urlError as URLError where urlError.code == .cancelled {
			throw urlError
		} catch {
			throw APIError.transport
		}
	}
}
