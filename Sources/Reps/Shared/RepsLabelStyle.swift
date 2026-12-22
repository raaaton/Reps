import SwiftUI

// Keep content symbols legible in both appearances.
struct RepsLabelStyle: LabelStyle {
  func makeBody(configuration: Configuration) -> some View {
    Label {
      configuration.title
    } icon: {
      configuration.icon.foregroundStyle(TrainingStyle.mark)
    }
    .labelStyle(.titleAndIcon)
  }
}
