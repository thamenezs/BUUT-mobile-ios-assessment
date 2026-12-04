enum APIError: Error, Equatable, Sendable {
	/// No connection, timeout, or forced offline: the repository may fall back to the cache.
	case transport
	/// The server answered with a non-2xx status: the repository may fall back to the cache.
	case invalidResponse
	/// The payload could not be decoded: surfaced as is, never hidden behind the cache.
	case decoding
}
