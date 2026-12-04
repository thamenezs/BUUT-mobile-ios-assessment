import Foundation
@testable import LocationsImproved

enum Fixtures {
	static let amsterdam = Location(name: "Amsterdam", latitude: 52.3547498, longitude: 4.8339215)
	static let mumbai = Location(name: "Mumbai", latitude: 19.0823998, longitude: 72.8111468)
	static let copenhagen = Location(name: "Copenhagen", latitude: 55.6713442, longitude: 12.523785)
	static let unnamed = Location(name: nil, latitude: 40.4380638, longitude: -3.7495758)
	static let all = [amsterdam, mumbai, copenhagen, unnamed]

	/// The real endpoint payload, including the item without a name.
	static let payload = Data("""
	{"locations":[
	{"name":"Amsterdam","lat":52.3547498,"long":4.8339215},
	{"name":"Mumbai","lat":19.0823998,"long":72.8111468},
	{"name":"Copenhagen","lat":55.6713442,"long":12.523785},
	{"lat":40.4380638,"long":-3.7495758}
	]}
	""".utf8)
}
