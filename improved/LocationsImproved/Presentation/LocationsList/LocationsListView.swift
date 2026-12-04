import SwiftUI

struct LocationsListView: View {
	@State private var viewModel: LocationsListViewModel

	init(viewModel: LocationsListViewModel) {
		_viewModel = State(initialValue: viewModel)
	}

	var body: some View {
		NavigationStack {
			Group {
				switch viewModel.state {
				case .loading:
					ProgressView()
						.controlSize(.large)
						.tint(Color("BrandColor"))
				case .loaded(let rows):
					List(rows) { row in
						LocationRow(model: row)
							.listRowSeparator(.hidden)
							.listRowBackground(Color.clear)
							.listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
					}
					.listStyle(.plain)
					.refreshable { await viewModel.load() }
				case .empty:
					ContentUnavailableView("No locations yet.", systemImage: "mappin.slash")
				case .failed(let message):
					LocationsErrorView(message: message, onRetry: retry)
				}
			}
			.frame(maxWidth: .infinity, maxHeight: .infinity)
			.background(Color(.systemGroupedBackground))
			.navigationTitle("Locations")
		}
		.fontDesign(.rounded)
		.task { await viewModel.load() }
	}

	private func retry() {
		Task { await viewModel.load() }
	}
}
