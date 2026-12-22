import SwiftUI

enum TrainingStyle {
  static let ink = Color(white: 0.075)
  static let paper = Color(uiColor: .systemBackground)
  static let mark = Color(uiColor: .label)
  static let surface = Color(uiColor: .secondarySystemBackground)
  static let title = Font.system(.largeTitle, weight: .bold).width(.condensed)
  static let heading = Font.system(.title2, weight: .bold)
  static let caption = Font.system(.caption, weight: .semibold)
}

extension View {
  func trainingList() -> some View {
    listStyle(.insetGrouped)
      .scrollContentBackground(.hidden)
      .background(TrainingStyle.paper)
      .listSectionSpacing(18)
  }

  func trainingHeader() -> some View {
    font(TrainingStyle.caption).tracking(1.2).textCase(.uppercase)
      .foregroundStyle(.secondary)
  }

  func trainingSpotlight() -> some View {
    frame(maxWidth: .infinity, alignment: .leading)
      .padding(20)
      .foregroundStyle(.white, Color(white: 0.78))
      .background(TrainingStyle.ink, in: .rect(cornerRadius: 26))
      .listRowBackground(Color.clear)
      .listRowInsets(EdgeInsets())
      .listRowSeparator(.hidden)
  }

  func trainingAction() -> some View {
    buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
      .tint(TrainingStyle.mark).foregroundStyle(TrainingStyle.paper)
      .labelStyle(.titleAndIcon).font(.headline)
  }
}

struct TrainingNumber: View {
  let value: String
  @ScaledMetric(relativeTo: .largeTitle) private var size = 44.0

  var body: some View {
    Text(value)
      .font(.system(size: size, weight: .bold))
      .tracking(-1.4).monospacedDigit()
      .lineLimit(1).minimumScaleFactor(0.55)
  }
}

// A white app tint in dark mode would hide the system switch thumb.
struct TrainingSwitchStyle: ToggleStyle {
  @Environment(\.colorScheme) private var scheme

  func makeBody(configuration: Configuration) -> some View {
    Toggle(configuration)
      .toggleStyle(.switch)
      .tint(Color(white: scheme == .dark ? 0.53 : 0.15))
  }
}

struct SettingLabel: View {
  let title: String
  let symbol: String
  let detail: String

  var body: some View {
    Label {
      VStack(alignment: .leading, spacing: 3) {
        Text(title).font(.body.weight(.medium))
        Text(detail).font(.subheadline).foregroundStyle(.secondary)
      }
    } icon: {
      Image(systemName: symbol)
    }
    .padding(.vertical, 4)
    .accessibilityElement(children: .combine)
  }
}
