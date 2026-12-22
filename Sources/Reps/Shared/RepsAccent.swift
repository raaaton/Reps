import SwiftUI

extension View {
  func repsProminentButton() -> some View {
    buttonStyle(.borderedProminent).tint(TrainingStyle.mark).foregroundStyle(TrainingStyle.paper)
      .labelStyle(.titleAndIcon)
  }
}

struct RepsConfirmationButton: View {
  let title: String
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      Image(systemName: "checkmark")
        .foregroundStyle(TrainingStyle.paper)
        .accessibilityLabel(title)
    }
    .buttonStyle(.glassProminent)
    .buttonBorderShape(.circle)
    .tint(TrainingStyle.mark)
  }
}
