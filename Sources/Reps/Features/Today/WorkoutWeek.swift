import RepsCore
import SportLiveSupport
import SwiftUI

struct WorkoutWeek: View {
  let snapshot: TrainingSnapshot
  let today: Date
  let history: [WorkoutSummary]
  @Binding var selection: Date?
  private var week: [Date] {
    let day = TrainingSnapshot.isoWeekday(on: today)
    return (1...7).compactMap { Calendar.current.date(byAdding: .day, value: $0 - day, to: today) }
  }
  var body: some View {
    let selected = selection ?? today
    ViewThatFits(in: .horizontal) {
      strip(selected)
      ScrollView(.horizontal) { strip(selected) }
    }
    .onChange(of: Calendar.current.startOfDay(for: today)) { selection = nil }
  }
  private func isPast(_ day: Date) -> Bool { day < Calendar.current.startOfDay(for: today) }
  private func completed(_ day: Date) -> [WorkoutSummary] {
    let key = WorkoutClock.dayKey(Int(day.timeIntervalSince1970 * 1000))
    return history.filter { $0.dayKey == key && $0.status == .completed }
  }
  private func strip(_ selected: Date) -> some View {
    HStack(spacing: 0) {
      ForEach(week, id: \.self) { date in
        let active = Calendar.current.isDate(selected, inSameDayAs: date)
        let done = !completed(date).isEmpty
        let planned = !isPast(date) && snapshot.schedule(on: date) != nil
        Button {
          selection = Calendar.current.isDate(date, inSameDayAs: today) ? nil : date
        } label: {
          VStack(spacing: 4) {
            Text(date, format: .dateTime.weekday(.narrow)).font(.caption.weight(.medium))
              .foregroundStyle(.secondary)
            Text(date, format: .dateTime.day()).font(.headline.bold()).monospacedDigit()
              .foregroundStyle(active ? TrainingStyle.paper : Color.primary)
              .padding(5).frame(minWidth: 32, minHeight: 32)
              .background(active ? TrainingStyle.mark : .clear, in: .circle)
            Image(systemName: done ? "checkmark" : "circle.fill")
              .font(.system(size: done ? 11 : 5, weight: .bold)).frame(height: 12)
              .foregroundStyle(.primary).opacity(done || planned ? 1 : 0)
          }.frame(minWidth: 44, maxWidth: .infinity, minHeight: 64).contentShape(Rectangle())
        }.buttonStyle(.plain)
          .accessibilityLabel(Text(date, format: .dateTime.weekday().month().day()))
          .accessibilityValue(
            done
              ? "Completed"
              : planned ? "Scheduled" : isPast(date) ? "No workout recorded" : "Rest day"
          )
          .accessibilityHint("Show this day")
          .accessibilityAddTraits(active ? .isSelected : [])
      }
    }
  }
}

struct DayPreview: View {
  let snapshot: TrainingSnapshot
  let today: Date
  let date: Date
  let history: [WorkoutSummary]

  var body: some View {
    let key = WorkoutClock.dayKey(Int(date.timeIntervalSince1970 * 1000))
    let results = history.filter { $0.dayKey == key && $0.status == .completed }
    if !results.isEmpty {
      Section("Completed") {
        ForEach(results) { result in
          NavigationLink {
            WorkoutHistoryDetail(workoutID: result.id)
          } label: {
            SettingLabel(
              title: result.name, symbol: "checkmark.circle",
              detail:
                "\(result.setCount) sets · \(WorkoutClock.date(result.startedAt).formatted(date: .omitted, time: .shortened))"
            )
          }
        }
      }
    } else if date < Calendar.current.startOfDay(for: today) {
      ContentUnavailableView("No Completed Workout", systemImage: "calendar")
    } else if let schedule = snapshot.schedule(on: date) {
      Section {
        NavigationLink {
          ScheduleDetailView(scheduleID: schedule.id)
        } label: {
          VStack(alignment: .leading, spacing: 4) {
            Text("Scheduled").trainingHeader()
            Text(schedule.name).font(TrainingStyle.title)
          }.padding(.vertical, 8)
        }
        ForEach(snapshot.workoutAssignments(for: schedule)) { assignment in
          ExerciseGoalRow(
            exercise: assignment.exercise, scheduleID: schedule.id,
            assignmentID: assignment.assignmentID, showsName: true)
        }
      }
    } else {
      ContentUnavailableView("Rest Day", systemImage: "moon.zzz")
    }
  }
}
