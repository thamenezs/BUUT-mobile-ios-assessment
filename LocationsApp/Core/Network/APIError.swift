import Foundation

enum APIError: Error, Equatable {
	case invalidResponse
	case decoding
	case transport
}
