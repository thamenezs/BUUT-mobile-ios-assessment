import UIKit

final class LocationsListViewController: UIViewController {
	override func viewDidLoad() {
		super.viewDidLoad()
		title = "Locations"
		navigationItem.largeTitleDisplayMode = .always
		view.backgroundColor = UIColor(named: "BrandColor") ?? .systemOrange
	}
}
