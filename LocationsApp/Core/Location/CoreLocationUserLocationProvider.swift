import CoreLocation
import Foundation

@MainActor
final class CoreLocationUserLocationProvider: NSObject, UserLocationProviding, CLLocationManagerDelegate {
	private static let requestTimeout: Duration = .seconds(5)

	private let manager = CLLocationManager()
	private var continuation: CheckedContinuation<Coordinate?, Never>?
	private var timeoutTask: Task<Void, Never>?

	override init() {
		super.init()
		manager.desiredAccuracy = kCLLocationAccuracyKilometer
		manager.delegate = self
	}

	func currentCoordinate() async -> Coordinate? {
		await withCheckedContinuation { continuation in
			if self.continuation != nil {
				continuation.resume(returning: nil)
				return
			}
			self.continuation = continuation
			switch manager.authorizationStatus {
			case .authorizedAlways, .authorizedWhenInUse:
				requestLocationWithTimeout()
			case .notDetermined:
				// No timeout while the system prompt is on screen: the user may take a while to answer.
				manager.requestWhenInUseAuthorization()
			default:
				finish(nil)
			}
		}
	}

	func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
		switch manager.authorizationStatus {
		case .authorizedAlways, .authorizedWhenInUse:
			guard continuation != nil else {
				return
			}
			requestLocationWithTimeout()
		case .denied, .restricted:
			finish(nil)
		default:
			break
		}
	}

	func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
		guard let location = locations.first else {
			finish(nil)
			return
		}
		finish(
			Coordinate(
				latitude: location.coordinate.latitude,
				longitude: location.coordinate.longitude
			)
		)
	}

	func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
		finish(nil)
	}

	private func requestLocationWithTimeout() {
		scheduleTimeout()
		manager.requestLocation()
	}

	private func scheduleTimeout() {
		timeoutTask?.cancel()
		timeoutTask = Task { [weak self] in
			try? await Task.sleep(for: Self.requestTimeout)
			guard !Task.isCancelled else {
				return
			}
			await self?.finish(nil)
		}
	}

	private func finish(_ coordinate: Coordinate?) {
		timeoutTask?.cancel()
		timeoutTask = nil
		guard let continuation else {
			return
		}
		self.continuation = nil
		continuation.resume(returning: coordinate)
	}
}
