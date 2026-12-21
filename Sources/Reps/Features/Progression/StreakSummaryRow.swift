import RepsCore
import SwiftUI

struct StreakSummaryRow: View {
  let days: Int
  @AppStorage(StreakDisplayUnit.preferenceKey) private var unit = StreakDisplayUnit.days

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Streak").trainingHeader()
      Menu {
        Picker("Streak Units", selection: $unit) {
          Text("Days").tag(StreakDisplayUnit.days)
          Text("Largest Unit").tag(StreakDisplayUnit.largestUnit)
        }
      } label: {
        HStack {
          Text(unit.label(days: days)).font(TrainingStyle.title).monospacedDigit()
          Image(systemName: "chevron.down").font(.footnote.bold()).foregroundStyle(.tint)
        }.frame(minHeight: 44)
      }
      .buttonStyle(.plain)
      .accessibilityLabel("Streak Units")
      .accessibilityValue(unit.label(days: days))
      .accessibilityHint("Choose days or the largest complete unit")
    }.padding(.vertical, 4).listRowSeparator(.hidden)
  }
}
