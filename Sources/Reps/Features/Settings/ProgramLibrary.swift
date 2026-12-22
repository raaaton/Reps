import RepsCore
import SwiftUI

struct ProgramLibrary: View {
  @Environment(\.dynamicTypeSize) private var size

  var body: some View {
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(spacing: 6))
      : AnyLayout(HStackLayout(spacing: 8))
    layout {
      NavigationLink {
        ExercisesView()
      } label: {
        shortcut("Exercises", "figure.strengthtraining.traditional")
      }
      NavigationLink {
        SkillsView()
      } label: {
        shortcut("Skills", "figure.gymnastics")
      }
      NavigationLink {
        WeightInventoryView()
      } label: {
        shortcut("Equipment", "backpack")
      }
    }
    .buttonStyle(.plain).padding(.horizontal, 18).padding(.vertical, 8)
    .background(TrainingStyle.paper)
  }

  private func shortcut(_ title: String, _ symbol: String) -> some View {
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(spacing: 6))
    return layout {
      Image(systemName: symbol).font(.title3).accessibilityHidden(true)
      Text(title).font(.footnote.weight(.semibold))
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity, minHeight: 44).padding(.vertical, 10)
    .background(TrainingStyle.surface, in: .rect(cornerRadius: 18))
    .contentShape(Rectangle())
  }
}

struct ProgramWorkoutRow: View {
  @EnvironmentObject private var store: TrainingStore
  @ObservedObject private var reminders = LocalReminderCoordinator.shared
  let schedule: TrainingSchedule
  let exercises: [TrainingExercise]
  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(TrainingLabels.weekday(schedule.weekday)).trainingHeader()
        Spacer()
        if !schedule.isEnabled {
          Text("Disabled").foregroundStyle(.secondary)
        } else if let minutes = schedule.reminderMinutes {
          let active =
            store.notificationPreferences.workoutsEnabled && reminders.authorization == .allowed
          Label {
            Text(TrainingLabels.time(minutes), style: .time)
          } icon: {
            Image(systemName: active ? "bell" : "bell.slash")
          }.accessibilityValue(active ? "Reminder on" : "Reminder off")
        }
      }.font(.footnote.weight(.medium))
      HStack {
        Text(schedule.name).font(TrainingStyle.heading)
        Spacer()
        Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(.secondary)
      }
      Text("\(exercises.count) exercises · \(exercises.reduce(0) { $0 + $1.setCount }) sets")
        .font(.subheadline.weight(.medium)).monospacedDigit()
      if !exercises.isEmpty {
        Text(exercises.map(\.displayName).joined(separator: " · "))
          .font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
      }
    }.padding(.vertical, 8).contentShape(Rectangle())
  }
}
