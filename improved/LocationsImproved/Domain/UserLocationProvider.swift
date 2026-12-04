/// Gives the user's current position, or `nil` when it is unavailable (denied, timeout, error).
/// A missing position is never an error: it only means the list is not reordered.
@MainActor
protocol UserLocationProvider {
	func currentCoordinate() async -> Coordinate?
}
