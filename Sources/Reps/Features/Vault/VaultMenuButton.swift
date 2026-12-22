import RepsCore
import SwiftUI
import UIKit

struct VaultMenuButton: View {
  let title: String
  let systemImage: String
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      Label {
        Text(title).foregroundStyle(.primary)
      } icon: {
        Image(
          uiImage: (UIImage(systemName: systemImage) ?? UIImage()).withTintColor(
            .label, renderingMode: .alwaysOriginal)
        )
        .renderingMode(.original)
      }.labelStyle(.titleAndIcon)
    }
  }
}
