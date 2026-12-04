import SwiftUI

struct LocationsErrorView: View {
	let message: String
	let onRetry: () -> Void

	var body: some View {
		ContentUnavailableView {
			Label("No connection", systemImage: "wifi.slash")
		} description: {
			Text(message)
		} actions: {
			Button("Try again", action: onRetry)
				.buttonStyle(.borderedProminent)
				.buttonBorderShape(.capsule)
		}
	}
}

#Preview {
	LocationsErrorView(message: LocationsListViewModel.errorMessage) {}
}
