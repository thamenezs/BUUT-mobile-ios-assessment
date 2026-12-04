import SwiftUI

@main
struct LocationsImprovedApp: App {
	@State private var viewModel = AppDependencies.makeLocationsListViewModel()

	var body: some Scene {
		WindowGroup {
			LocationsListView(viewModel: viewModel)
		}
	}
}
