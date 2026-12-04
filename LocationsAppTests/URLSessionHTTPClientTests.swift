import XCTest
@testable import LocationsApp

final class URLProtocolStub: URLProtocol {
	static var result: Result<(HTTPURLResponse, Data), Error>?

	override class func canInit(with request: URLRequest) -> Bool {
		true
	}

	override class func canonicalRequest(for request: URLRequest) -> URLRequest {
		request
	}

	override func startLoading() {
		guard let result = URLProtocolStub.result else {
			return
		}

		switch result {
		case let .success((response, data)):
			client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
			client?.urlProtocol(self, didLoad: data)
			client?.urlProtocolDidFinishLoading(self)
		case let .failure(error):
			client?.urlProtocol(self, didFailWithError: error)
		}
	}

	override func stopLoading() {}
}

final class URLSessionHTTPClientTests: XCTestCase {
	override func tearDown() {
		URLProtocolStub.result = nil
		super.tearDown()
	}

	func test_request_withStatus200_returnsData() async throws {
		let expected = Data("ok".utf8)
		URLProtocolStub.result = .success((
			HTTPURLResponse(
				url: Endpoint.locations.url,
				statusCode: 200,
				httpVersion: nil,
				headerFields: nil
			)!,
			expected
		))

		let sut = makeSUT()
		let data = try await sut.request(from: .locations)

		XCTAssertEqual(data, expected)
	}

	func test_request_withNon2xxStatus_throwsInvalidResponse() async {
		URLProtocolStub.result = .success((
			HTTPURLResponse(
				url: Endpoint.locations.url,
				statusCode: 500,
				httpVersion: nil,
				headerFields: nil
			)!,
			Data()
		))

		let sut = makeSUT()

		do {
			_ = try await sut.request(from: .locations)
			XCTFail("Expected APIError.invalidResponse")
		} catch let error as APIError {
			XCTAssertEqual(error, .invalidResponse)
		} catch {
			XCTFail("Expected APIError.invalidResponse, got \(error)")
		}
	}

	func test_request_withTransportFailure_throwsTransport() async {
		URLProtocolStub.result = .failure(URLError(.notConnectedToInternet))

		let sut = makeSUT()

		do {
			_ = try await sut.request(from: .locations)
			XCTFail("Expected APIError.transport")
		} catch let error as APIError {
			XCTAssertEqual(error, .transport)
		} catch {
			XCTFail("Expected APIError.transport, got \(error)")
		}
	}

	func test_request_whenForcedOffline_throwsTransport() async {
		let sut = makeSUT(isForcedOffline: { true })

		do {
			_ = try await sut.request(from: .locations)
			XCTFail("Expected APIError.transport")
		} catch let error as APIError {
			XCTAssertEqual(error, .transport)
		} catch {
			XCTFail("Expected APIError.transport, got \(error)")
		}
	}

	func test_defaultSession_usesShortRequestTimeout() {
		let configuration = URLSessionHTTPClient.defaultSession.configuration

		XCTAssertEqual(configuration.timeoutIntervalForRequest, 10)
		XCTAssertFalse(configuration.waitsForConnectivity)
	}

	func test_request_withTimeout_throwsTransport() async {
		URLProtocolStub.result = .failure(URLError(.timedOut))

		let sut = makeSUT()

		do {
			_ = try await sut.request(from: .locations)
			XCTFail("Expected APIError.transport")
		} catch let error as APIError {
			XCTAssertEqual(error, .transport)
		} catch {
			XCTFail("Expected APIError.transport, got \(error)")
		}
	}

	private func makeSUT(
		isForcedOffline: @escaping () -> Bool = { false }
	) -> URLSessionHTTPClient {
		let configuration = URLSessionConfiguration.ephemeral
		configuration.protocolClasses = [URLProtocolStub.self]
		let session = URLSession(configuration: configuration)
		return URLSessionHTTPClient(session: session, isForcedOffline: isForcedOffline)
	}
}

