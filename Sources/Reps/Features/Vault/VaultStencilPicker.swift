import RepsCore
import SwiftUI

struct VaultStencilPicker: View {
  @EnvironmentObject private var vault: PhotoVaultStore
  @Environment(\.dismiss) private var dismiss
  let session: UUID
  @Binding var selection: VaultPhotoCapturePlan.Stencil

  var body: some View {
    VaultPrivacySurface {
      if vault.allows(session) {
        List {
          Section {
            option(.latestMatchingPose) { Text("Latest Matching Pose") }
            option(.none) { Text("None") }
          }
          ForEach(VaultPhotoCollection.days(vault.photos)) { day in
            Section(WorkoutLabels.day(day.id)) {
              ForEach(Array(day.photos.enumerated()), id: \.element.id) { index, photo in
                option(.photo(photo.id)) {
                  HStack(spacing: 12) {
                    VaultThumbnail(photo: photo, session: session)
                      .frame(width: 56, height: 64)
                    Text(photo.metadata.pose?.label ?? "Unassigned Pose")
                  }
                }
                .accessibilityLabel(
                  "\(photo.metadata.pose?.label ?? "Unassigned Pose"), photo \(index + 1) of \(day.photos.count)"
                )
              }
            }
          }
        }
      } else {
        ContentUnavailableView("Vault Locked", systemImage: "lock.fill")
      }
    }
    .navigationTitle("Stencil")
    .navigationBarTitleDisplayMode(.inline)
  }

  private func option<Label: View>(
    _ value: VaultPhotoCapturePlan.Stencil, @ViewBuilder label: () -> Label
  ) -> some View {
    Button {
      guard vault.allows(session), !vault.gate.covered else { return }
      selection = value
      dismiss()
    } label: {
      HStack {
        label().foregroundStyle(.primary)
        Spacer()
        if selection == value {
          Image(systemName: "checkmark").accessibilityHidden(true)
        }
      }
    }
    .accessibilityAddTraits(selection == value ? .isSelected : [])
  }
}
