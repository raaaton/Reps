import RepsCore
import SwiftUI

struct PlanningView: View {
  @EnvironmentObject private var store: TrainingStore
  @Environment(\.dynamicTypeSize) private var size
  @State private var editing: TrainingSchedule?
  @State private var deleting: TrainingSchedule?
  @State private var busy = false
  @State private var error: String?

  var body: some View {
    TrainingContent { snapshot in
      List {
        if size.isAccessibilitySize {
          ProgramLibrary().listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
        }
        Section("Weekly Schedule") {
          ForEach(snapshot.schedules.sorted { $0.weekday < $1.weekday }) { schedule in
            Button {
              editing = schedule
            } label: {
              ProgramWorkoutRow(schedule: schedule, exercises: snapshot.exercises(for: schedule))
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
      }
      .trainingList()
      .safeAreaInset(edge: .top, spacing: 0) {
        if !size.isAccessibilitySize { ProgramLibrary() }
      }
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
            editing = snapshot.newWorkout()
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
    .navigationTitle("Program").navigationBarTitleDisplayMode(.inline)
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
  @State private var creatingFirstExercise = false
  @State private var newExercise: TrainingExercise?
  @State private var query = ""
  @State private var saving = false
  @State private var error: String?
  @State private var editMode: EditMode = .inactive
  @State private var skillDraft: SkillAssignment?
  @State private var newSkillBlock = false
  private let initialSnapshot: TrainingSnapshot
  private var snapshot: TrainingSnapshot {
    if case .ready(let current) = store.phase { return current }
    return initialSnapshot
  }
  let isNew: Bool

  init(schedule: TrainingSchedule, snapshot: TrainingSnapshot, isNew: Bool = false) {
    _draft = State(initialValue: schedule)
    self.initialSnapshot = snapshot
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
        Button(
          snapshot.exercises.isEmpty ? "Create Exercise" : "Add Exercises", systemImage: "plus"
        ) {
          if snapshot.exercises.isEmpty {
            creatingFirstExercise = true
          } else {
            selecting = true
          }
        }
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
        WorkoutReminderTime(name: "Reminder", minutes: draft.reminderMinutes) {
          draft.reminderMinutes = $0
        }
        if draft.reminderMinutes != nil {
          WorkoutReminderSwitch(saving: $saving, inEditor: true)
        }
      } header: {
        Text("Notifications")
      } footer: {
        if draft.reminderMinutes != nil {
          Text(
            "The switch applies immediately to all workouts with a reminder. Save this workout to keep its time."
          )
        }
      }
    }
    .environment(\.editMode, $editMode)
    .disabled(saving)
    .navigationTitle(isNew ? "New Workout" : "Edit Workout")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Cancel", systemImage: "xmark") { dismiss() }.tint(TrainingStyle.mark).labelStyle(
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
    .sheet(isPresented: $creatingFirstExercise) {
      NavigationStack {
        ExerciseEditor(exercise: TrainingExercise.newExercise(), isNew: true) { saved in
          if saved.isEnabled { draft.addExercise(saved.id) }
        }
      }
    }
    .sheet(isPresented: $selecting, onDismiss: { query = "" }) {
      NavigationStack {
        List {
          Section {
            Button("Create Exercise", systemImage: "plus") {
              var exercise = TrainingExercise.newExercise()
              exercise.name = query.trimmingCharacters(in: .whitespacesAndNewlines)
              newExercise = exercise
            }
          } footer: {
            Text("New exercises are saved to your library even if you cancel this workout.")
          }
          ForEach(
            snapshot.exercises.filter {
              $0.isEnabled && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query))
            }
          ) { exercise in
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
        .searchable(text: $query, prompt: "Find an exercise")
        .sheet(item: $newExercise) { exercise in
          NavigationStack {
            ExerciseEditor(exercise: exercise, isNew: true) { saved in
              if saved.isEnabled { draft.addExercise(saved.id) }
              query = ""
            }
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
    let schedule = draft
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
