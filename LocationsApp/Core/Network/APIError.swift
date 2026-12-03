import Foundation

enum APIError: Error, Equatable {
	case invalidURL
	case invalidResponse
	case decoding
	case transport
}
