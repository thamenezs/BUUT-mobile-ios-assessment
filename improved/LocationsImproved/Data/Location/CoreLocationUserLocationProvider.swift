import CoreLocation

/// One-shot, When-In-Use position at kilometer accuracy (enough to compare cities, cheap on battery).
/// Returns `nil` on denied, restricted, error, or when no fix arrives within 5 s of the request.
/// The timeout starts only once permission is granted, never while the system prompt is on screen.
@MainActor
final class CoreLocationUserLocationProvider: NSObject, UserLocationProvider {
	private static let fixTimeout: Duration = .seconds(5)

	private let manager = CLLocationManager()
	/// Callers waiting for the same in-flight request; all of them get the same answer.
	private var waiters: [CheckedContinuation<Coordinate?, Never>] = []
	private var timeoutTask: Task<Void, Never>?

	override init() {
		super.init()
		manager.desiredAccuracy = kCLLocationAccuracyKilometer
		manager.delegate = self
	}

	func currentCoordinate() async -> Coordinate? {
		await withCheckedContinuation { continuation in
			waiters.append(continuation)
			guard waiters.count == 1 else {
				return
			}
			switch manager.authorizationStatus {
			case .authorizedAlways, .authorizedWhenInUse:
				requestFix()
			case .notDetermined:
				manager.requestWhenInUseAuthorization()
			default:
				finish(with: nil)
			}
		}
	}

	private func requestFix() {
		timeoutTask?.cancel()
		timeoutTask = Task { [weak self] in
			try? await Task.sleep(for: Self.fixTimeout)
			guard !Task.isCancelled else {
				return
			}
			self?.finish(with: nil)
		}
		manager.requestLocation()
	}

	private func handleAuthorizationChange(_ status: CLAuthorizationStatus) {
		guard !waiters.isEmpty else {
			return
		}
		switch status {
		case .authorizedAlways, .authorizedWhenInUse:
			requestFix()
		case .denied, .restricted:
			finish(with: nil)
		default:
			break
		}
	}

	private func finish(with coordinate: Coordinate?) {
		timeoutTask?.cancel()
		timeoutTask = nil
		let pending = waiters
		waiters.removeAll()
		pending.forEach { $0.resume(returning: coordinate) }
	}
}

// The manager is created on the main actor, so Core Location calls its delegate on the main thread.
extension CoreLocationUserLocationProvider: CLLocationManagerDelegate {
	nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
		let status = manager.authorizationStatus
		MainActor.assumeIsolated {
			handleAuthorizationChange(status)
		}
	}

	nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
		let coordinate = locations.last.map {
			Coordinate(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)
		}
		MainActor.assumeIsolated {
			finish(with: coordinate)
		}
	}

	nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
		MainActor.assumeIsolated {
			finish(with: nil)
		}
	}
}
