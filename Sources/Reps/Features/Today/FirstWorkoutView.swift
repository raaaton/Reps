import RepsCore
import SwiftUI

struct FirstWorkoutView: View {
  let snapshot: TrainingSnapshot
  @State private var draft: TrainingSchedule?

  var body: some View {
    ScrollView {
      VStack(spacing: 24) {
        Image(systemName: "dumbbell.fill")
          .font(.system(.largeTitle, weight: .semibold))
          .imageScale(.large)
          .accessibilityHidden(true)
        VStack(spacing: 8) {
          Text("Create your first workout")
            .font(.largeTitle.bold())
            .accessibilityAddTraits(.isHeader)
          Text("Choose a day, add your exercises and set your targets.")
            .foregroundStyle(.secondary)
        }
        VStack(spacing: 12) {
          Button {
            draft = snapshot.newWorkout()
          } label: {
            Label("Create Workout", systemImage: "plus").frame(maxWidth: .infinity)
          }
          .trainingAction()
          NavigationLink {
            TrainingTransferView()
          } label: {
            Label("Import from Files", systemImage: "square.and.arrow.down")
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(.bordered)
          .buttonBorderShape(.capsule)
          NavigationLink("Set Up Equipment") { WeightInventoryView() }
            .frame(minHeight: 44)
        }
        .controlSize(.large)
      }
      .multilineTextAlignment(.center)
      .frame(maxWidth: 420)
      .frame(maxWidth: .infinity)
      .padding(.horizontal, 24)
      .padding(.vertical, 56)
    }
    .sheet(item: $draft) { schedule in
      NavigationStack {
        ScheduleEditor(schedule: schedule, snapshot: snapshot, isNew: true)
      }
    }
  }
}
