import RepsCore
import SwiftUI

struct PlanningView: View {
  @EnvironmentObject private var store: TrainingStore
  @State private var editing: TrainingSchedule?
  @State private var deleting: TrainingSchedule?
  @State private var busy = false
  @State private var error: String?

  var body: some View {
    TrainingContent { snapshot in
      List {
        Section("Weekly Schedule") {
          ForEach(Array(snapshot.schedules.enumerated()), id: \.element.id) { index, schedule in
            Button {
              editing = schedule
            } label: {
              let exercises = snapshot.exercises(for: schedule)
              HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                  Text(TrainingLabels.weekday(schedule.weekday)).trainingHeader()
                  Text(schedule.name).font(TrainingStyle.heading)
                  Text(
                    "\(exercises.count) exercises · \(exercises.reduce(0){ $0 + $1.setCount }) sets"
                  )
                  .font(.subheadline).foregroundStyle(.secondary)
                  if !schedule.isEnabled {
                    Text("Disabled").font(.subheadline.weight(.semibold))
                  }
                }
                Spacer(minLength: 0)
                TrainingNumber(value: String(format: "%02d", index + 1))
                  .foregroundStyle(.tertiary).accessibilityHidden(true)
              }
              .padding(.vertical, 8).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .listRowBackground(TrainingStyle.surface)
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
              Button("Delete", systemImage: "trash", role: .destructive) { deleting = schedule }
                .tint(.red)
                .labelStyle(.titleAndIcon)
                .buttonStyle(.automatic)
            }
            .contextMenu {
              Button("Edit", systemImage: "pencil") { editing = schedule }
              RepsDestructiveButton("Delete", systemImage: "trash") { deleting = schedule }
            }
          }
          if snapshot.schedules.isEmpty {
            ContentUnavailableView(
              "No Workouts", systemImage: "calendar",
              description: Text("Add a workout with the + button."))
          }
        }
        Section("Library") {
          NavigationLink {
            ExercisesView()
          } label: {
            Label("Exercises", systemImage: "figure.strengthtraining.traditional")
          }
          SkillsNavigationRow()
          NavigationLink {
            WeightInventoryView()
          } label: {
            Label("Added Weight", systemImage: "backpack")
          }
        }
      }
      .trainingList()
      .disabled(busy)
      .sheet(item: $editing) { schedule in
        NavigationStack {
          ScheduleEditor(
            schedule: schedule, snapshot: snapshot,
            isNew: !snapshot.schedules.contains { $0.id == schedule.id })
        }
      }
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button("Add Workout", systemImage: "plus") {
            if let day = (1...7).first(where: { day in
              !snapshot.schedules.contains { $0.weekday == day }
            }) {
              editing = TrainingSchedule(
                id: UUID().uuidString, name: "", weekday: day,
                isEnabled: snapshot.exercises.contains { $0.isEnabled },
                reminderMinutes: nil, exerciseIDs: [])
            }
          }.tint(TrainingStyle.mark)
            .disabled(busy || snapshot.schedules.count == 7)
        }
      }
      .repsConfirmation(
        "Delete This Workout?",
        isPresented: Binding(
          get: { deleting != nil }, set: { if !$0 { deleting = nil } }
        ), presenting: deleting
      ) { schedule in
        Button("Delete Workout", role: .destructive) { delete(schedule) }
        Button("Cancel", role: .cancel) { deleting = nil }
      } message: { schedule in
        Text(
          "“\(schedule.name)” will be removed from the schedule. Its exercises will be kept."
        )
      }
      .alert(
        "Unable to Delete",
        isPresented: Binding(
          get: { error != nil }, set: { if !$0 { error = nil } }
        )
      ) {
        Button("OK", role: .cancel) {}
      } message: {
        Text(error ?? "")
      }
    }
    .navigationTitle("Program")
  }

  private func delete(_ schedule: TrainingSchedule) {
    busy = true
    Task {
      defer { busy = false }
      do { try await store.deleteSchedule(id: schedule.id) } catch {
        self.error = error.localizedDescription
      }
    }
  }
}

struct ScheduleEditor: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var store: TrainingStore
  @State private var draft: TrainingSchedule
  @State private var selecting = false
  @State private var saving = false
  @State private var error: String?
  @State private var editMode: EditMode = .inactive
  @State private var reminderRequested: Bool
  @State private var choosingTime = false
  @State private var skillDraft: SkillAssignment?
  @State private var newSkillBlock = false
  @State private var chosenTime = Date()
  let snapshot: TrainingSnapshot
  let isNew: Bool

  init(schedule: TrainingSchedule, snapshot: TrainingSnapshot, isNew: Bool = false) {
    _draft = State(initialValue: schedule)
    _reminderRequested = State(initialValue: schedule.reminderMinutes != nil)
    self.snapshot = snapshot
    self.isNew = isNew
  }

  var body: some View {
    Form {
      Section {
        TextField("Name", text: $draft.name)
        Picker("Day", selection: $draft.weekday) {
          ForEach(1...7, id: \.self) { day in
            if !snapshot.schedules.contains(where: { $0.id != draft.id && $0.weekday == day }) {
              Text(TrainingLabels.weekday(day)).tag(day)
            }
          }
        }
        Toggle("Workout Enabled", isOn: $draft.isEnabled)
      }
      Section {
        ForEach(draft.exerciseIDs, id: \.self) { id in
          let exerciseID = draft.exerciseID(for: id)
          if let exercise = snapshot.definition(exerciseID: exerciseID) {
            VStack(alignment: .leading, spacing: 2) {
              WorkoutExerciseRow(
                exercise: snapshot.definition(
                  exerciseID: exerciseID, variantID: draft.variantIDs[id])
                  ?? exercise,
                setCount: Binding(
                  get: { draft.setCounts[id] ?? 4 },
                  set: { draft.setCounts[id] = $0 })
              )
              if snapshot.variants.filter({ $0.exerciseID == exercise.parentExerciseID }).count > 1
              {
                Picker(
                  "Progression for \(exercise.name)",
                  selection: Binding(
                    get: { draft.variantIDs[id] ?? exercise.variantID },
                    set: { draft.variantIDs[id] = $0 }
                  )
                ) {
                  ForEach(
                    snapshot.variants.filter {
                      $0.exerciseID == exercise.parentExerciseID
                        && (!$0.isArchived || $0.id == draft.variantIDs[id])
                    }
                  ) { variant in
                    Text(variant.displayName + (variant.isArchived ? " (Archived)" : "")).tag(
                      variant.id)
                  }
                }.pickerStyle(.menu).labelsHidden().moveDisabled(true).deleteDisabled(true)
              }
            }
            .swipeActions(edge: .trailing) {
              Button("Delete", systemImage: "trash", role: .destructive) {
                draft.removeAssignment(id)
              }.tint(.red).labelStyle(.titleAndIcon)
            }
          }
        }
        .onMove { draft.exerciseIDs.move(fromOffsets: $0, toOffset: $1) }
        .onDelete { offsets in
          let ids = offsets.map { draft.exerciseIDs[$0] }
          for id in ids { draft.removeAssignment(id) }
        }
        Button("Add Exercises", systemImage: "plus") { selecting = true }
          .moveDisabled(true).deleteDisabled(true)
      } header: {
        HStack {
          Text("Exercises")
          Spacer()
          EditButton().textCase(nil)
        }
      }
      ScheduleSkillSection(schedule: $draft, definitions: snapshot.skills) { assignment, isNew in
        newSkillBlock = isNew
        skillDraft = assignment
      }
      Section {
        Toggle("Add a Reminder", isOn: $reminderRequested)
        if reminderRequested, let minutes = draft.reminderMinutes {
          DatePicker(
            "Time",
            selection: Binding(
              get: { TrainingLabels.time(minutes) },
              set: {
                let components = Calendar.current.dateComponents([.hour, .minute], from: $0)
                draft.reminderMinutes = (components.hour ?? 0) * 60 + (components.minute ?? 0)
              }
            ), displayedComponents: .hourAndMinute)
        } else if reminderRequested {
          Button("Choose a Time", systemImage: "clock") { choosingTime = true }
        }
      } footer: {
        Text(
          "Enable workout reminders in Settings → Notifications. Starting a workout removes its reminder for that day."
        )
      }
    }
    .environment(\.editMode, $editMode)
    .disabled(saving)
    .navigationTitle(isNew ? "New Workout" : "Edit Workout")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Cancel", systemImage: "xmark") { dismiss() }.tint(.white).labelStyle(
          .iconOnly
        ).disabled(saving)
      }
      ToolbarItem(placement: .confirmationAction) {
        RepsConfirmationButton(title: "Save") {
          save()
        }.labelStyle(.iconOnly).disabled(saving)
      }
    }
    .interactiveDismissDisabled(saving)
    .sheet(item: $skillDraft) { assignment in
      NavigationStack {
        SkillBlockEditor(assignment: assignment, definitions: snapshot.skills, isNew: newSkillBlock)
        { saved in
          if let index = draft.skills.firstIndex(where: { $0.id == saved.id }) {
            draft.skills[index] = saved
          } else {
            draft.skills.append(saved)
          }
          skillDraft = nil
        }
      }.environment(\.editMode, .constant(.inactive))
    }
    .sheet(isPresented: $selecting) {
      NavigationStack {
        List {
          if !snapshot.exercises.contains(where: { $0.isEnabled }) {
            ContentUnavailableView(
              "No Active Exercises", systemImage: "figure.strengthtraining.traditional",
              description: Text("Add or enable an exercise in Program → Exercises."))
          }
          ForEach(snapshot.exercises.filter(\.isEnabled)) { exercise in
            let count = draft.exerciseIDs.count { draft.exerciseID(for: $0) == exercise.id }
            Button {
              draft.addExercise(exercise.id)
            } label: {
              LabeledContent {
                if count > 0 { Text("\(count) added") }
              } label: {
                Label(exercise.name, systemImage: "plus.circle")
              }
            }
            .accessibilityHint("Adds a row for this exercise to the workout")
          }
        }
        .navigationTitle("Add Exercises")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .confirmationAction) {
            RepsConfirmationButton(title: "Done") {
              selecting = false
            }.labelStyle(.iconOnly)
          }
        }
      }
    }
    .sheet(isPresented: $choosingTime) {
      NavigationStack {
        DatePicker("Reminder Time", selection: $chosenTime, displayedComponents: .hourAndMinute)
          .datePickerStyle(.wheel)
          .padding()
          .navigationTitle("Reminder Time")
          .navigationBarTitleDisplayMode(.inline)
          .toolbar {
            ToolbarItem(placement: .cancellationAction) {
              Button("Cancel", systemImage: "xmark") { choosingTime = false }.foregroundStyle(
                .white
              ).labelStyle(.iconOnly)
            }
            ToolbarItem(placement: .confirmationAction) {
              Button("Choose") {
                let components = Calendar.current.dateComponents(
                  [.hour, .minute], from: chosenTime)
                draft.reminderMinutes = (components.hour ?? 0) * 60 + (components.minute ?? 0)
                choosingTime = false
              }
            }
          }
      }
      .presentationDetents([.medium, .large])
    }
    .alert(
      "Unable to Save",
      isPresented: Binding(
        get: { error != nil }, set: { if !$0 { error = nil } }
      )
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(error ?? "")
    }
  }

  private func save() {
    guard !reminderRequested || draft.reminderMinutes != nil else {
      error = "Choose a time for this reminder, or turn it off."
      return
    }
    var schedule = draft
    if !reminderRequested { schedule.reminderMinutes = nil }
    saving = true
    Task {
      defer { saving = false }
      do {
        try await store.saveSchedule(schedule, creating: isNew)
        dismiss()
      } catch { self.error = error.localizedDescription }
    }
  }
}
