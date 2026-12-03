import Foundation

struct Endpoint {
	let url: URL
}

extension Endpoint {
	static let locations = Endpoint(
		url: URL(string: "https://raw.githubusercontent.com/abnamrocoesd/assignment-ios/main/locations.json")!
	)
}
