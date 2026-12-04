import CoreLocation
import Foundation

final class CoreLocationUserLocationProvider: NSObject, UserLocationProviding, CLLocationManagerDelegate {
	private let manager = CLLocationManager()
	private var continuation: CheckedContinuation<Coordinate?, Never>?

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
				manager.requestLocation()
			case .notDetermined:
				manager.requestWhenInUseAuthorization()
			default:
				finish(nil)
			}
		}
	}

	func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
		switch manager.authorizationStatus {
		case .authorizedAlways, .authorizedWhenInUse:
			manager.requestLocation()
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

	private func finish(_ coordinate: Coordinate?) {
		continuation?.resume(returning: coordinate)
		continuation = nil
	}
}
