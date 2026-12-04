import Foundation

struct URLSessionHTTPClient: HTTPClient {
	/// Fails a stalled request after 10 s (default is 60 s) so the repository can serve the cache quickly.
	static let defaultSession: URLSession = {
		let configuration = URLSessionConfiguration.default
		configuration.timeoutIntervalForRequest = 10
		configuration.waitsForConnectivity = false
		return URLSession(configuration: configuration)
	}()

	private let session: URLSession
	private let isForcedOffline: @Sendable () -> Bool

	init(
		session: URLSession = URLSessionHTTPClient.defaultSession,
		isForcedOffline: @escaping @Sendable () -> Bool = URLSessionHTTPClient.launchArgumentForcesOffline
	) {
		self.session = session
		self.isForcedOffline = isForcedOffline
	}

	func data(from url: URL) async throws -> Data {
		if isForcedOffline() {
			throw APIError.transport
		}

		do {
			let (data, response) = try await session.data(from: url)
			guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
				throw APIError.invalidResponse
			}
			return data
		} catch let error as APIError {
			throw error
		} catch let error as URLError where error.code == .cancelled {
			throw CancellationError()
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			throw APIError.transport
		}
	}

	/// Debug-only hook: the `LocationsImproved Offline` scheme passes `-forceOffline` to exercise the cache.
	@Sendable
	static func launchArgumentForcesOffline() -> Bool {
		#if DEBUG
		ProcessInfo.processInfo.arguments.contains("-forceOffline")
		#else
		false
		#endif
	}
}
