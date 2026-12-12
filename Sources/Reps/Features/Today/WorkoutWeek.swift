import RepsCore
import SportLiveSupport
import SwiftUI

struct WorkoutWeek: View {
  let snapshot: TrainingSnapshot
  let today: Date
  let history: [WorkoutSummary]
  @Environment(\.repsAccent) private var accent
  @State private var selection: Date?
  private var week: [Date] {
    let day = TrainingSnapshot.isoWeekday(on: today)
    return (1...7).compactMap { Calendar.current.date(byAdding: .day, value: $0 - day, to: today) }
  }
  var body: some View {
    let selected = selection ?? today
    Section("This Week") {
      ViewThatFits(in: .horizontal) {
        strip(selected).fixedSize(horizontal: true, vertical: false).frame(maxWidth: .infinity)
        ScrollView(.horizontal) { strip(selected) }
      }.listRowInsets(EdgeInsets(top: 6, leading: 4, bottom: 6, trailing: 4))
      let entries = completed(selected)
      if !entries.isEmpty {
        ForEach(entries) { item in
          NavigationLink {
            WorkoutHistoryDetail(workoutID: item.id)
          } label: {
            Label("\(item.name) · \(item.setCount) sets", systemImage: "checkmark.circle")
          }
        }
      } else if let schedule = snapshot.schedule(on: selected), !isPast(selected) {
        NavigationLink {
          ScheduleDetailView(scheduleID: schedule.id)
        } label: {
          LabeledContent(schedule.name, value: TrainingLabels.weekday(schedule.weekday))
        }
      } else {
        Text(isPast(selected) ? "No completed workout" : "Rest Day").foregroundStyle(.secondary)
      }
    }.onChange(of: Calendar.current.startOfDay(for: today)) { selection = nil }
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
          selection = date
        } label: {
          VStack(spacing: 5) {
            Text(date, format: .dateTime.weekday(.narrow)).font(.caption.weight(.medium))
              .foregroundStyle(.secondary)
            Text(date, format: .dateTime.day()).font(.body.weight(.semibold))
              .foregroundStyle(active ? RepsAccentColors(accent).ink : Color.primary)
              .padding(5).frame(minWidth: 32, minHeight: 32)
              .background(active ? RepsAccentColors(accent).fill : .clear, in: .circle)
            Image(systemName: done ? "checkmark" : "circle.fill")
              .font(.system(size: done ? 11 : 5, weight: .bold)).frame(height: 12)
              .foregroundStyle(.tint).opacity(done || planned ? 1 : 0)
          }.frame(minWidth: 44).contentShape(Rectangle())
        }.buttonStyle(.plain)
          .accessibilityLabel(Text(date, format: .dateTime.weekday().month().day()))
          .accessibilityValue(
            done
              ? "Completed"
              : planned ? "Scheduled" : isPast(date) ? "No workout recorded" : "Rest day"
          )
          .accessibilityAddTraits(active ? .isSelected : [])
      }
    }
  }
}
