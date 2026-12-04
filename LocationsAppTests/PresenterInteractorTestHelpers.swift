import Foundation
@testable import LocationsApp

final class LocationRepositoryStub: LocationRepository {
	var result: Result<[Location], Error>

	init(result: Result<[Location], Error>) {
		self.result = result
	}

	func fetchLocations() async throws -> [Location] {
		try result.get()
	}
}

@MainActor
final class InteractorStub: LocationsListInteractorProtocol {
	private var pages: [[Location]]
	private var allLocations: [Location]
	private var pageSize: Int
	private var index = 0
	var error: Error?

	init(pages: [[Location]], error: Error? = nil) {
		self.pages = pages
		self.allLocations = pages.flatMap { $0 }
		self.pageSize = pages.first?.count ?? allLocations.count
		if self.pageSize == 0 {
			self.pageSize = max(allLocations.count, 1)
		}
		self.error = error
	}

	func loadFirstPage() async throws -> [Location] {
		if let error {
			throw error
		}
		index = 0
		guard !pages.isEmpty else {
			return []
		}
		return pages[0]
	}

	func loadNextPage() async throws -> [Location] {
		if let error {
			throw error
		}
		index += 1
		guard index < pages.count else {
			return []
		}
		return pages[index]
	}

	func nearestLocation(to coordinate: Coordinate) -> Location? {
		guard !allLocations.isEmpty else {
			return nil
		}
		return allLocations.min { lhs, rhs in
			let left = hypot(lhs.latitude - coordinate.latitude, lhs.longitude - coordinate.longitude)
			let right = hypot(rhs.latitude - coordinate.latitude, rhs.longitude - coordinate.longitude)
			return left < right
		}
	}

	func prioritizeNearest(to coordinate: Coordinate) -> (nearby: Location, firstPage: [Location])? {
		guard let nearby = nearestLocation(to: coordinate) else {
			return nil
		}
		allLocations.removeAll { $0 == nearby }
		allLocations.insert(nearby, at: 0)
		let end = min(pageSize, allLocations.count)
		let firstPage = Array(allLocations[0..<end])
		pages = stride(from: 0, to: allLocations.count, by: pageSize).map { start in
			Array(allLocations[start..<min(start + pageSize, allLocations.count)])
		}
		index = 0
		return (nearby, firstPage)
	}
}

final class UserLocationStub: UserLocationProviding {
	var coordinate: Coordinate?

	init(coordinate: Coordinate? = nil) {
		self.coordinate = coordinate
	}

	func currentCoordinate() async -> Coordinate? {
		coordinate
	}
}

/// Holds `currentCoordinate` until `release()` so tests can paginate mid-enrichment.
@MainActor
final class GatedUserLocationStub: UserLocationProviding {
	private let coordinate: Coordinate?
	private var hasBeenRequested = false
	private var requestWaiters: [CheckedContinuation<Void, Never>] = []
	private var coordinateWaiter: CheckedContinuation<Coordinate?, Never>?

	init(coordinate: Coordinate?) {
		self.coordinate = coordinate
	}

	func currentCoordinate() async -> Coordinate? {
		hasBeenRequested = true
		let waiters = requestWaiters
		requestWaiters = []
		waiters.forEach { $0.resume() }

		return await withCheckedContinuation { continuation in
			coordinateWaiter = continuation
		}
	}

	func waitUntilRequested() async {
		if hasBeenRequested {
			return
		}
		await withCheckedContinuation { continuation in
			requestWaiters.append(continuation)
		}
	}

	func release() {
		coordinateWaiter?.resume(returning: coordinate)
		coordinateWaiter = nil
	}
}

/// Forwards to a real interactor but can pause `loadNextPage` to reproduce races.
@MainActor
final class GateablePagingInteractor: LocationsListInteractorProtocol {
	private let base: LocationsListInteractor
	private(set) var loadNextPageCallCount = 0
	private var nextPageGate: CheckedContinuation<Void, Never>?
	var shouldGateNextPage = false

	init(locations: [Location], pageSize: Int = 2) {
		base = LocationsListInteractor(
			repository: LocationRepositoryStub(result: .success(locations)),
			pageSize: pageSize
		)
	}

	func loadFirstPage() async throws -> [Location] {
		try await base.loadFirstPage()
	}

	func loadNextPage() async throws -> [Location] {
		loadNextPageCallCount += 1
		if shouldGateNextPage {
			shouldGateNextPage = false
			await withCheckedContinuation { continuation in
				nextPageGate = continuation
			}
			try Task.checkCancellation()
		}
		return try await base.loadNextPage()
	}

	func nearestLocation(to coordinate: Coordinate) -> Location? {
		base.nearestLocation(to: coordinate)
	}

	func prioritizeNearest(to coordinate: Coordinate) -> (nearby: Location, firstPage: [Location])? {
		base.prioritizeNearest(to: coordinate)
	}

	func resumeNextPage() {
		nextPageGate?.resume()
		nextPageGate = nil
	}
}

final class ViewSpy: LocationsListViewProtocol {
	enum Call: Equatable {
		case loading
		case show([LocationViewModel])
		case append([LocationViewModel])
		case empty
		case error(String)
	}

	private(set) var calls: [Call] = []

	func showLoading() {
		calls.append(.loading)
	}

	func show(items: [LocationViewModel]) {
		calls.append(.show(items))
	}

	func append(items: [LocationViewModel]) {
		calls.append(.append(items))
	}

	func showEmpty() {
		calls.append(.empty)
	}

	func showError(message: String) {
		calls.append(.error(message))
	}
}
