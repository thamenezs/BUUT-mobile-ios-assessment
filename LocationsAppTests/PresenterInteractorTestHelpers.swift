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

final class InteractorStub: LocationsListInteractorProtocol {
	private var pages: [[Location]]
	private var index = 0
	var error: Error?

	init(pages: [[Location]], error: Error? = nil) {
		self.pages = pages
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
