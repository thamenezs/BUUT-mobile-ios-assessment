import XCTest
@testable import LocationsApp

final class FileLocationCacheStoreTests: XCTestCase {
	private var filename = ""

	override func setUp() {
		super.setUp()
		filename = "test-locations-\(UUID().uuidString).json"
	}

	override func tearDown() {
		let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
		try? FileManager.default.removeItem(at: caches.appendingPathComponent(filename))
		super.tearDown()
	}

	func test_load_withoutSave_returnsNil() throws {
		let sut = FileLocationCacheStore(filename: filename)

		let loaded = try sut.load()

		XCTAssertNil(loaded)
	}

	func test_saveThenLoad_returnsSameLocations() throws {
		let sut = FileLocationCacheStore(filename: filename)
		let locations = [
			Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83),
			Location(name: nil, latitude: 40.43, longitude: -3.74)
		]

		try sut.save(locations)
		let loaded = try sut.load()

		XCTAssertEqual(loaded, locations)
	}

	func test_save_overwritesPreviousData() throws {
		let sut = FileLocationCacheStore(filename: filename)
		let first = [Location(name: "Amsterdam", latitude: 52.35, longitude: 4.83)]
		let second = [Location(name: "Mumbai", latitude: 19.08, longitude: 72.81)]

		try sut.save(first)
		try sut.save(second)
		let loaded = try sut.load()

		XCTAssertEqual(loaded, second)
	}

	func test_load_decodesItemWithoutName() throws {
		let sut = FileLocationCacheStore(filename: filename)
		let locations = [Location(name: nil, latitude: 40.43, longitude: -3.74)]

		try sut.save(locations)
		let loaded = try sut.load()

		XCTAssertEqual(loaded?.count, 1)
		XCTAssertNil(loaded?.first?.name)
		XCTAssertEqual(loaded?.first?.latitude ?? 0, 40.43, accuracy: 0.0001)
		XCTAssertEqual(loaded?.first?.longitude ?? 0, -3.74, accuracy: 0.0001)
	}
}
