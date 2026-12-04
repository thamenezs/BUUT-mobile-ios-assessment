import SwiftUI

struct LocationRow: View {
	let model: LocationViewModel

	var body: some View {
		HStack(spacing: 12) {
			icon

			VStack(alignment: .leading, spacing: 4) {
				HStack(spacing: 8) {
					Text(model.title)
						.font(.headline)
						.foregroundStyle(.primary)

					if model.isNearby {
						Text("Near you")
							.font(.caption.bold())
							.foregroundStyle(onBrandForeground)
							.padding(.horizontal, 8)
							.padding(.vertical, 4)
							.background(Capsule().fill(iconColor))
					}
				}

				Text(model.subtitle)
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}

			Spacer(minLength: 0)
		}
		.padding(14)
		.background(
			RoundedRectangle(cornerRadius: 16)
				.fill(Color(.secondarySystemGroupedBackground))
				.shadow(color: iconColor.opacity(model.isNearby ? 0.28 : 0.15), radius: 8, x: 0, y: 4)
				.overlay {
					if model.isNearby {
						RoundedRectangle(cornerRadius: 16)
							.strokeBorder(iconColor, lineWidth: 2)
					}
				}
		)
		.accessibilityElement(children: .combine)
		.accessibilityLabel(accessibilityLabel)
	}

	private var iconColor: Color {
		Color(model.iconColorName)
	}

	/// Light brand fills need dark glyphs; darker fills keep white.
	private var onBrandForeground: Color {
		switch model.iconColorName {
		case "BrandYellow", "BrandCyan":
			return Color(white: 0.12)
		default:
			return .white
		}
	}

	private var icon: some View {
		RoundedRectangle(cornerRadius: 10)
			.fill(iconColor)
			.frame(width: 44, height: 44)
			.overlay {
				Image(systemName: model.isNearby ? "location.fill" : "mappin.and.ellipse")
					.foregroundStyle(onBrandForeground)
					.font(.system(size: 18).bold())
					.accessibilityHidden(true)
			}
			.accessibilityHidden(true)
	}

	private var accessibilityLabel: String {
		if model.isNearby {
			return "\(model.title), Near you, \(model.subtitle)"
		}
		return "\(model.title), \(model.subtitle)"
	}
}
