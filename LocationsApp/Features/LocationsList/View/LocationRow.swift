import SwiftUI

struct LocationRow: View {
	let model: LocationViewModel

	var body: some View {
		HStack(spacing: 12) {
			RoundedRectangle(cornerRadius: 10, style: .continuous)
				.fill(
					LinearGradient(
						colors: [Color("BrandPurple"), Color("BrandPink")],
						startPoint: .topLeading,
						endPoint: .bottomTrailing
					)
				)
				.frame(width: 44, height: 44)
				.overlay {
					Image(systemName: "mappin.and.ellipse")
						.foregroundStyle(.white)
						.font(.system(size: 18, weight: .semibold))
						.accessibilityHidden(true)
				}
				.accessibilityHidden(true)

			VStack(alignment: .leading, spacing: 4) {
				Text(model.title)
					.font(.headline)
					.foregroundStyle(.primary)
				Text(model.subtitle)
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}

			Spacer(minLength: 0)
		}
		.padding(14)
		.background(
			RoundedRectangle(cornerRadius: 16, style: .continuous)
				.fill(Color(.secondarySystemGroupedBackground))
				.shadow(color: Color("BrandPurple").opacity(0.15), radius: 8, x: 0, y: 4)
		)
		.accessibilityElement(children: .combine)
	}
}

