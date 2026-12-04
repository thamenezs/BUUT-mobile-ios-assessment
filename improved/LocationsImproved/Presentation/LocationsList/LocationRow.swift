import SwiftUI

struct LocationRow: View {
	let model: LocationRowModel

	var body: some View {
		HStack(spacing: 12) {
			LocationIcon(color: model.iconColor, isNearby: model.isNearby)

			VStack(alignment: .leading, spacing: 4) {
				HStack(spacing: 8) {
					Text(model.title)
						.font(.headline)

					if model.isNearby {
						NearYouBadge(color: model.iconColor)
					}
				}

				Text(model.subtitle)
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}

			Spacer(minLength: 0)
		}
		.padding(14)
		.background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
		.overlay {
			if model.isNearby {
				RoundedRectangle(cornerRadius: 16)
					.strokeBorder(Color(model.iconColor.rawValue), lineWidth: 2)
			}
		}
		.shadow(color: Color(model.iconColor.rawValue).opacity(model.isNearby ? 0.28 : 0.15), radius: 8, y: 4)
		.accessibilityElement(children: .combine)
	}
}

#Preview {
	VStack {
		LocationRow(model: LocationRowModel(location: Location(name: "Copenhagen", latitude: 55.67, longitude: 12.52), isNearby: true))
		LocationRow(model: LocationRowModel(location: Location(name: nil, latitude: 40.44, longitude: -3.75), isNearby: false))
	}
	.padding()
}
