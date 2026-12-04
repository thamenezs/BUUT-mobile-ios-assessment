import UIKit
import SwiftUI

final class LocationsListViewController: UIViewController {
	var presenter: LocationsListPresenterProtocol!

	private var items: [LocationViewModel] = []

	private lazy var tableView: UITableView = {
		let tableView = UITableView(frame: .zero, style: .insetGrouped)
		tableView.translatesAutoresizingMaskIntoConstraints = false
		tableView.dataSource = self
		tableView.delegate = self
		tableView.separatorStyle = .none
		tableView.backgroundColor = .systemGroupedBackground
		tableView.register(UITableViewCell.self, forCellReuseIdentifier: "LocationCell")
		tableView.refreshControl = refreshControl
		return tableView
	}()

	private lazy var refreshControl: UIRefreshControl = {
		let control = UIRefreshControl()
		control.tintColor = UIColor(named: "BrandColor")
		control.addTarget(self, action: #selector(didPullToRefresh), for: .valueChanged)
		return control
	}()

	private lazy var loadingIndicator: UIActivityIndicatorView = {
		let indicator = UIActivityIndicatorView(style: .large)
		indicator.translatesAutoresizingMaskIntoConstraints = false
		indicator.hidesWhenStopped = true
		indicator.color = UIColor(named: "BrandColor")
		return indicator
	}()

	private lazy var emptyLabel: UILabel = {
		let label = UILabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.text = "No locations yet."
		label.textAlignment = .center
		label.textColor = .secondaryLabel
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.isHidden = true
		return label
	}()

	private lazy var errorLabel: UILabel = {
		let label = UILabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.textAlignment = .center
		label.textColor = .secondaryLabel
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.numberOfLines = 0
		return label
	}()

	private lazy var retryButton: UIButton = {
		var configuration = UIButton.Configuration.filled()
		configuration.title = "Try again"
		configuration.baseBackgroundColor = UIColor(named: "BrandColor") ?? .systemPurple
		configuration.cornerStyle = .capsule
		let button = UIButton(configuration: configuration)
		button.translatesAutoresizingMaskIntoConstraints = false
		button.addTarget(self, action: #selector(didTapRetry), for: .touchUpInside)
		return button
	}()

	private lazy var errorStack: UIStackView = {
		let stack = UIStackView(arrangedSubviews: [errorLabel, retryButton])
		stack.translatesAutoresizingMaskIntoConstraints = false
		stack.axis = .vertical
		stack.spacing = 16
		stack.alignment = .center
		stack.isHidden = true
		return stack
	}()

	override func viewDidLoad() {
		super.viewDidLoad()
		title = "Locations"
		navigationItem.largeTitleDisplayMode = .always
		view.backgroundColor = .systemGroupedBackground
		applyBrandNavigationBarStyle()
		setupLayout()
		presenter.viewDidLoad()
	}

	override func viewDidDisappear(_ animated: Bool) {
		super.viewDidDisappear(animated)
		presenter.viewDidDisappear()
	}

	override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
		super.traitCollectionDidChange(previousTraitCollection)
		guard traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) else {
			return
		}
		applyBrandNavigationBarStyle()
	}

	private func applyBrandNavigationBarStyle() {
		guard let navigationBar = navigationController?.navigationBar else {
			return
		}
		let brandColor = UIColor(named: "BrandColor") ?? .systemPurple
		let appearance = UINavigationBarAppearance()
		appearance.configureWithDefaultBackground()
		appearance.largeTitleTextAttributes = [
			.foregroundColor: brandColor,
			.font: UIFont.systemFont(ofSize: 34, weight: .heavy).rounded()
		]
		appearance.titleTextAttributes = [
			.foregroundColor: brandColor,
			.font: UIFont.systemFont(ofSize: 17, weight: .bold).rounded()
		]
		navigationBar.standardAppearance = appearance
		navigationBar.scrollEdgeAppearance = appearance
		navigationBar.tintColor = brandColor
	}

	private func setupLayout() {
		view.addSubview(tableView)
		view.addSubview(loadingIndicator)
		view.addSubview(emptyLabel)
		view.addSubview(errorStack)

		NSLayoutConstraint.activate([
			tableView.topAnchor.constraint(equalTo: view.topAnchor),
			tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

			loadingIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
			loadingIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor),

			emptyLabel.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
			emptyLabel.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
			emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),

			errorStack.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
			errorStack.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
			errorStack.centerYAnchor.constraint(equalTo: view.centerYAnchor)
		])
	}

	@objc
	private func didPullToRefresh() {
		presenter.didPullToRefresh()
	}

	@objc
	private func didTapRetry() {
		presenter.viewDidLoad()
	}

	private func showContent() {
		loadingIndicator.stopAnimating()
		refreshControl.endRefreshing()
		emptyLabel.isHidden = true
		errorStack.isHidden = true
		tableView.isScrollEnabled = true
		tableView.accessibilityElementsHidden = false
	}
}

extension LocationsListViewController: LocationsListViewProtocol {
	func showLoading() {
		emptyLabel.isHidden = true
		errorStack.isHidden = true
		if items.isEmpty {
			// Keep the table visible so the large title stays anchored to a scroll view.
			tableView.isScrollEnabled = false
			tableView.accessibilityElementsHidden = true
			loadingIndicator.startAnimating()
		}
	}

	func show(items: [LocationViewModel]) {
		self.items = items
		showContent()
		tableView.reloadData()
	}

	func append(items: [LocationViewModel]) {
		guard !items.isEmpty else {
			return
		}
		let start = self.items.count
		self.items.append(contentsOf: items)
		let indexPaths = (start..<self.items.count).map { IndexPath(row: $0, section: 0) }
		showContent()
		tableView.insertRows(at: indexPaths, with: .automatic)
	}

	func showEmpty() {
		items = []
		loadingIndicator.stopAnimating()
		refreshControl.endRefreshing()
		tableView.reloadData()
		tableView.isScrollEnabled = false
		tableView.accessibilityElementsHidden = true
		errorStack.isHidden = true
		emptyLabel.isHidden = false
	}

	func showError(message: String) {
		items = []
		loadingIndicator.stopAnimating()
		refreshControl.endRefreshing()
		tableView.reloadData()
		tableView.isScrollEnabled = false
		tableView.accessibilityElementsHidden = true
		emptyLabel.isHidden = true
		errorLabel.text = message
		errorStack.isHidden = false
	}
}

extension LocationsListViewController: UITableViewDataSource, UITableViewDelegate {
	func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		items.count
	}

	func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		let cell = tableView.dequeueReusableCell(withIdentifier: "LocationCell", for: indexPath)
		let model = items[indexPath.row]
		cell.selectionStyle = .none
		cell.backgroundColor = .clear
		cell.contentConfiguration = UIHostingConfiguration {
			LocationRow(model: model)
		}
		.margins(.all, 8)
		return cell
	}

	func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
		guard indexPath.row == items.count - 1 else {
			return
		}
		presenter.didReachEndOfList()
	}
}

private extension UIFont {
	func rounded() -> UIFont {
		guard let descriptor = fontDescriptor.withDesign(.rounded) else {
			return self
		}
		return UIFont(descriptor: descriptor, size: pointSize)
	}
}
