import Foundation

struct Coordinate: Equatable {
	let latitude: Double
	let longitude: Double
}

protocol UserLocationProviding {
	func currentCoordinate() async -> Coordinate?
}
