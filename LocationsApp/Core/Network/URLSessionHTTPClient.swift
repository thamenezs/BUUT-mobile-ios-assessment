import Foundation

final class URLSessionHTTPClient: HTTPClient {
	private let session: URLSession
	/// Launch argument `-forceOffline` makes the client fail before hitting the network.
	/// Use the `LocationsApp Offline` scheme to exercise the disk cache in Simulator.
	private let isForcedOffline: () -> Bool

	init(
		session: URLSession = .shared,
		isForcedOffline: @escaping () -> Bool = {
			ProcessInfo.processInfo.arguments.contains("-forceOffline")
		}
	) {
		self.session = session
		self.isForcedOffline = isForcedOffline
	}

	func request(from endpoint: Endpoint) async throws -> Data {
		if isForcedOffline() {
			throw APIError.transport
		}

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
