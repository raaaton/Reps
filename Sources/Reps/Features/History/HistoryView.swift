import RepsCore
import SwiftUI

struct HistoryView: View {
  @EnvironmentObject private var store: TrainingStore
  @State private var adding = false
  @State private var byExercise = false
  @State private var query = ""
  private var months: [(key: String, values: [WorkoutSummary])] {
    let source = store.workouts.history.filter {
      query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) || $0.dayKey.contains(query)
    }
    return Dictionary(grouping: source, by: { String($0.dayKey.prefix(7)) })
      .map { (key: $0.key, values: $0.value) }.sorted { $0.key > $1.key }
  }
  @State private var deleting: WorkoutSummary?
  @State private var busy = false
  @State private var error: String?

  var body: some View {
    TrainingContent { _ in
      List {
        Section {
          Picker("Show", selection: $byExercise) {
            Text("Workouts").tag(false)
            Text("Exercises").tag(true)
          }.pickerStyle(.segmented)
        }.listRowBackground(Color.clear)
        if byExercise {
          ExerciseHistoryIndex(query: query)
        } else {
          if store.workouts.history.isEmpty {
            ContentUnavailableView(
              "No Recorded Workouts", systemImage: "clock.arrow.circlepath",
              description: Text(
                "Your workouts will appear here. Use + to record a past workout.")
            )
            .listRowBackground(Color.clear)
          }
          if !store.workouts.history.isEmpty && months.isEmpty {
            ContentUnavailableView.search(text: query).listRowBackground(Color.clear)
          }
          ForEach(months, id: \.key) { month in
            Section {
              ForEach(month.values) { workout in
                NavigationLink {
                  WorkoutHistoryDetail(workoutID: workout.id)
                } label: {
                  HStack(spacing: 16) {
                    if let date = TrainingAnalytics.date(for: workout.dayKey) {
                      VStack(spacing: 1) {
                        Text(date, format: .dateTime.weekday(.abbreviated)).font(
                          .caption.weight(.bold)
                        ).foregroundStyle(.secondary)
                        Text(date, format: .dateTime.day()).font(.title.bold())
                          .monospacedDigit()
                      }.frame(minWidth: 46).padding(6).background(
                        TrainingStyle.surface, in: .rect(cornerRadius: 16))
                    }
                    VStack(alignment: .leading, spacing: 3) {
                      Text(workout.name).font(.title3.bold())
                      Text(
                        "\(workout.setCount) sets"
                          + (workout.status == .cancelled ? " · Canceled" : "")
                      )
                      .font(.subheadline).foregroundStyle(.secondary)
                    }
                  }.padding(.vertical, 2)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                  Button("Delete", systemImage: "trash", role: .destructive) { deleting = workout }
                    .tint(.red)
                    .labelStyle(.titleAndIcon)
                }
                .contextMenu {
                  RepsDestructiveButton("Delete", systemImage: "trash") { deleting = workout }
                }
              }
            } header: {
              if let date = TrainingAnalytics.date(for: month.key + "-01") {
                Text(date, format: .dateTime.month(.wide).year())
              }
            }
          }
        }
      }
      .trainingList()
      .disabled(busy)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          NavigationLink {
            SkillHistoryView()
          } label: {
            Label("Skill Practices", systemImage: "figure.gymnastics")
          }
        }
        ToolbarItem(placement: .primaryAction) {
          Button("Add Workout", systemImage: "plus") { adding = true }.tint(TrainingStyle.mark)
            .disabled(busy)
        }
      }
      .sheet(isPresented: $adding) { ManualWorkoutEditor() }
      .repsConfirmation(
        "Delete This Workout?",
        isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
        presenting: deleting
      ) { workout in
        Button("Delete Workout", role: .destructive) { delete(workout) }
        Button("Cancel", role: .cancel) { deleting = nil }
      } message: { workout in
        Text(
          "“\(workout.name)” from \(WorkoutLabels.day(workout.dayKey)) and all its sets will be deleted from history. Your program will be kept."
        )
      }
      .alert(
        "Unable to Delete",
        isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button("OK", role: .cancel) { error = nil }
      } message: {
        Text(error ?? "")
      }
    }
    .navigationTitle("History")
    .searchable(text: $query, prompt: byExercise ? "Find an exercise" : "Workout or date")
    .onChange(of: byExercise) { query = "" }
  }

  private func delete(_ workout: WorkoutSummary) {
    guard !busy else { return }
    deleting = nil
    busy = true
    Task {
      defer { busy = false }
      do { try await store.deleteHistoricalWorkout(id: workout.id) } catch {
        self.error = error.localizedDescription
      }
    }
  }
}

struct WorkoutHistoryDetail: View {
  @EnvironmentObject private var store: TrainingStore
  let workoutID: String
  @State private var editing = false
  @State private var workout: WorkoutSession?
  @State private var error: String?
  private var exists: Bool { store.workouts.history.contains { $0.id == workoutID } }

  var body: some View {
    Group {
      if !exists {
        ContentUnavailableView(
          "Workout Deleted", systemImage: "clock.arrow.circlepath",
          description: Text("This workout is no longer in your history."))
      } else if let workout {
        WorkoutSummaryList(workout: workout)
      } else if let error {
        ContentUnavailableView {
          Label("Workout Unavailable", systemImage: "exclamationmark.triangle")
        } description: {
          Text(error)
        } actions: {
          Button("Try Again") { Task { await load() } }
        }
      } else {
        ProgressView("Loading…")
      }
    }
    .navigationTitle(workout?.name ?? "Workout")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      if exists, workout != nil {
        ToolbarItem(placement: .primaryAction) {
          Button("Edit", systemImage: "pencil") { editing = true }.tint(TrainingStyle.mark)
            .labelStyle(.iconOnly)
        }
      }
    }
    .sheet(isPresented: $editing) {
      if let workout { ManualWorkoutEditor(workout: workout) }
    }
    .task(id: store.historyRevision) {
      if exists { await load() } else { workout = nil }
    }
  }

  private func load() async {
    do {
      workout = try await store.workout(id: workoutID)
      error = nil
    } catch { self.error = error.localizedDescription }
  }
}

struct WorkoutSummaryList: View {
  @EnvironmentObject private var store: TrainingStore
  let workout: WorkoutSession
  var showsProgression = false
  @State private var reports: [ExerciseReport] = []
  @State private var reportError: String?

  var body: some View {
    List {
      Section {
        VStack(alignment: .leading, spacing: 8) {
          Text(WorkoutLabels.day(workout.dayKey)).trainingHeader()
            .accessibilityLabel("Date, \(WorkoutLabels.day(workout.dayKey))")
          let status =
            workout.status == .completed
            ? "Completed" : workout.status == .cancelled ? "Canceled" : "In Progress"
          Text(status).font(TrainingStyle.title).accessibilityLabel("Status, \(status)")
          let sets = workout.exercises.reduce(0) { $0 + $1.sets.count }
          let exercises = workout.exercises.count { !$0.sets.isEmpty }
          Text("\(exercises) exercises · \(sets) working sets").font(.headline).monospacedDigit()
          if let elapsed = workout.totalElapsedMS {
            Text("Total Time").trainingHeader().padding(.top, 8)
            Text(WorkoutLabels.elapsed(elapsed)).font(.title.bold()).monospacedDigit()
          }
        }.trainingSpotlight()
      }
      ForEach(workout.exercises) { exercise in
        Section(exercise.definition.displayName) {
          ForEach(exercise.sets) { set in
            if let components = set.components, !components.isEmpty {
              DisclosureGroup {
                bodyWeightRow(set)
                let load = AvailableLoad(grams: set.weightGrams, components: components)
                if load.dumbbellMode != nil {
                  Text(load.packingList)
                } else {
                  ForEach(components) { component in
                    LabeledContent(
                      component.displayName, value: "\(WorkoutLabels.weight(component.grams)) kg")
                  }
                }
              } label: {
                LabeledContent("Set \(set.number)", value: WorkoutLabels.performance(set))
              }
            } else {
              VStack(alignment: .leading, spacing: 4) {
                LabeledContent("Set \(set.number)", value: WorkoutLabels.performance(set))
                bodyWeightRow(set)
                if set.weightGrams > 0, set.components == nil {
                  Text("Composition not recorded").font(.caption).foregroundStyle(.secondary)
                }
              }
            }
          }
          if exercise.sets.isEmpty { Text("No Recorded Sets").foregroundStyle(.secondary) }
          if showsProgression, workout.status == .completed {
            if let report = reports.first(where: { $0.exerciseID == exercise.definition.id }) {
              ForEach(Array(report.facts.enumerated()), id: \.offset) { _, fact in
                ProgressFactLabel(fact: fact).font(.subheadline).foregroundStyle(.secondary)
              }
            }
            if case .ready(let snapshot) = store.phase,
              snapshot.exercises.contains(where: { $0.id == exercise.definition.id })
            {
              DisclosureGroup("Next Workout") {
                ExerciseWorkoutGoals(exercise: exercise.definition)
              }
            }
          }
          if let feeling = exercise.feelingTenths {
            RecordedEffortRow(code: feeling, tracking: exercise.definition.tracking)
          }
        }
      }
      if let support = workout.support {
        ForEach([SupportKind.warmUp, .stretch], id: \.self) { kind in
          Section(kind == .warmUp ? "Warm-up" : "Stretch") {
            ForEach(support.steps.filter { $0.kind == kind }) { step in
              VStack(alignment: .leading, spacing: 4) {
                Text(step.name).font(.headline)
                if let reps = step.repetitions {
                  Text("Set \(step.number): \(reps) reps · Bodyweight").foregroundStyle(.secondary)
                } else if let duration = step.durationMS {
                  Text("Hold \(step.number): \(WorkoutLabels.time(duration))").foregroundStyle(
                    .secondary)
                } else {
                  Text("Not completed").foregroundStyle(.secondary)
                }
              }
            }
          }
        }
      }
      if let skills = workout.skills {
        ForEach(skills.blocks) { SkillPracticeResultSections(practice: $0) }
      }
      if let reportError { Section { Text(reportError).foregroundStyle(.secondary) } }
    }
    .trainingList()
    .task(id: store.historyRevision) {
      guard showsProgression, workout.status == .completed else { return }
      do {
        let data = try await store.progressReports(workoutID: workout.id)
        guard !Task.isCancelled else { return }
        reports = data
        reportError = nil
      } catch { if !Task.isCancelled { reportError = error.localizedDescription } }
    }
  }

  @ViewBuilder
  private func bodyWeightRow(_ set: WorkoutSet) -> some View {
    if let grams = set.bodyWeightLoadGrams, grams > 0 {
      LabeledContent("Body Weight Contribution", value: "\(WorkoutLabels.displayedLoad(grams)) kg")
        .font(.caption).foregroundStyle(.secondary)
    }
  }
}
